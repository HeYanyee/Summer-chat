import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../utils/robot_ble.dart';
import '../utils/robot_commands.dart';

/// 挂载结果
class RobotAttachResult {
  final bool ok;
  final bool videoAvailable;
  final bool cmdAvailable;
  final String msg;

  const RobotAttachResult({
    required this.ok,
    this.videoAvailable = false,
    this.cmdAvailable = false,
    this.msg = '',
  });
}

/// 发送结果
class RobotSendResult {
  final bool ok;
  final String msg;

  const RobotSendResult(this.ok, this.msg);
}

/// 手机 ↔ 机器人通信服务（单例）。
///
/// - 命令：写 0xFFE2（新固件）；旧固件无此特征时 cmdAvailable=false，
///   UI 应提示并禁用命令（视频仍走 0xFFE1 旧协议，保持兼容）。
/// - 接收：订阅 0xFFE1 通知并解复用——
///     首字节 0x01：视频分块（剥掉类型头后按 AA55 帧协议重组）
///     首字节 0x02：应答文本（UTF-8 JSON，解析为 RobotReply）
///     其它：视为旧固件裸视频分块，整包透传给视频流
/// - attach/detach 引用计数：摄像头页、命令面板可同时挂载，最后一个
///   detach 时取消订阅并释放。
class RobotCommandService {
  RobotCommandService._();

  static final RobotCommandService instance = RobotCommandService._();

  BluetoothDevice? _device;
  BluetoothCharacteristic? _videoChar; // 0xFFE1 NOTIFY
  BluetoothCharacteristic? _cmdChar; // 0xFFE2 WRITE
  StreamSubscription<List<int>>? _sub;
  RobotAttachResult? _lastResult;
  int _ref = 0;
  bool _busy = false;

  final StreamController<Uint8List> _videoCtrl =
      StreamController<Uint8List>.broadcast();
  final StreamController<RobotReply> _replyCtrl =
      StreamController<RobotReply>.broadcast();

  /// 最近一条机器人应答（命令面板实时显示）
  final ValueNotifier<RobotReply?> lastReply = ValueNotifier<RobotReply?>(null);

  /// 固件是否支持命令通道
  final ValueNotifier<bool> cmdAvailable = ValueNotifier<bool>(false);

  Stream<Uint8List> get videoChunks => _videoCtrl.stream;
  Stream<RobotReply> get replies => _replyCtrl.stream;

  bool get isAttached => _ref > 0 && _device != null;

  /// 挂载（可重入）：连接/发现服务/订阅 0xFFE1，返回各通道可用性。
  Future<RobotAttachResult> attach(BluetoothDevice device) async {
    final sameDevice =
        _device != null && _device!.remoteId == device.remoteId;

    // 已在同一设备上挂载：引用 +1 直接返回（避免重复发现/订阅）
    if (!_busy && sameDevice && _ref > 0) {
      _ref++;
      return _lastResult ??
          const RobotAttachResult(ok: true, msg: '已挂载');
    }

    // 正在挂载（如摄像头页与命令面板并发）：等待完成后复用
    while (_busy) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    if (sameDevice && _ref > 0) {
      _ref++;
      return _lastResult ?? const RobotAttachResult(ok: true, msg: '已挂载');
    }

    _busy = true;
    try {
      await _release();
      _device = device;
      _ref = 1;
      try {
        final connected = FlutterBluePlus.connectedDevices
            .any((d) => d.remoteId == device.remoteId);
        if (!connected) {
          await device.connect(timeout: const Duration(seconds: 15));
        }
        await device.discoverServices(timeout: 10);

        BluetoothService? svc;
        for (final s in device.servicesList) {
          if (_sameGuid(s.uuid, robotServiceGuid)) {
            svc = s;
            break;
          }
        }
        if (svc == null) {
          _lastResult = RobotAttachResult(
            ok: false,
            msg: '未找到机器人服务（${robotServiceGuid.str128}）',
          );
          return _lastResult!;
        }
        for (final c in svc.characteristics) {
          if (_sameGuid(c.uuid, robotCharGuid)) _videoChar = c;
          if (_sameGuid(c.uuid, robotCmdGuid)) _cmdChar = c;
        }
        _lastResult = RobotAttachResult(
          ok: true,
          videoAvailable: _videoChar != null,
          cmdAvailable: _cmdChar != null,
          msg: _videoChar == null
              ? '未找到视频特征'
              : '已连接视频通道${_cmdChar == null ? '（固件不支持命令 0xFFE2）' : ''}',
        );
        cmdAvailable.value = _cmdChar != null;

        if (_videoChar != null) {
          await _videoChar!.setNotifyValue(true);
          _sub = _videoChar!.onValueReceived.listen(_onRaw);
        }
        return _lastResult!;
      } catch (e) {
        debugPrint('机器人通信挂载失败: $e');
        await _release();
        _lastResult = RobotAttachResult(
          ok: false,
          msg: '挂载失败: $e',
        );
        return _lastResult!;
      }
    } finally {
      _busy = false;
    }
  }

  /// 释放一次挂载；引用归零时取消订阅/关通知。
  Future<void> detach(BluetoothDevice device) async {
    if (_device == null || _device!.remoteId != device.remoteId) return;
    _ref = _ref <= 1 ? 0 : _ref - 1;
    if (_ref <= 0) {
      await _release();
    }
  }

  Future<void> _release() async {
    try {
      await _sub?.cancel();
    } catch (_) {}
    _sub = null;
    final v = _videoChar;
    _videoChar = null;
    _cmdChar = null;
    _device = null;
    _ref = 0;
    cmdAvailable.value = false;
    try {
      if (v != null) {
        await v.setNotifyValue(false).catchError((_) => false);
      }
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // 接收解复用
  // ---------------------------------------------------------------------------

  void _onRaw(List<int> raw) {
    if (raw.isEmpty) return;
    final t = raw[0];
    if (t == 0x01) {
      // 视频分块：剥类型头，按 AA55 帧协议继续重组
      _videoCtrl.add(Uint8List.fromList(raw.sublist(1)));
      return;
    }
    if (t == 0x02) {
      // 应答文本（UTF-8 JSON）
      try {
        final text = utf8.decode(raw.sublist(1));
        final reply = RobotReply.fromText(text);
        lastReply.value = reply;
        _replyCtrl.add(reply);
        debugPrint('机器人应答: ${reply.summarize()}');
      } catch (e) {
        debugPrint('应答解析失败: $e');
      }
      return;
    }
    // 旧固件：整包即 AA55 视频分块（无类型头）
    _videoCtrl.add(Uint8List.fromList(raw));
  }

  // ---------------------------------------------------------------------------
  // 命令发送
  // ---------------------------------------------------------------------------

  Future<RobotSendResult> sendRaw(Uint8List payload, {String label = '命令'}) async {
    final c = _cmdChar;
    if (c == null) {
      return const RobotSendResult(
          false, '机器人固件未实现命令特征（0xFFE2），仅支持视频');
    }
    try {
      await c.write(payload);
      debugPrint('已发送命令: $label');
      return RobotSendResult(true, '$label 已发送');
    } catch (e) {
      debugPrint('命令发送失败($label): $e');
      return RobotSendResult(false, '$label 发送失败: $e');
    }
  }

  Future<RobotSendResult> sendStartVideo() =>
      sendRaw(RobotCommands.cmdStartVideo(), label: RobotCommands.nameOf(RobotCommands.startVideo));
  Future<RobotSendResult> sendStopVideo() =>
      sendRaw(RobotCommands.cmdStopVideo(), label: RobotCommands.nameOf(RobotCommands.stopVideo));
  Future<RobotSendResult> sendSnap() =>
      sendRaw(RobotCommands.cmdSnap(), label: RobotCommands.nameOf(RobotCommands.snap));
  Future<RobotSendResult> sendGetPose() =>
      sendRaw(RobotCommands.cmdGetPose(), label: RobotCommands.nameOf(RobotCommands.getPose));
  Future<RobotSendResult> sendGetSound() =>
      sendRaw(RobotCommands.cmdGetSound(), label: RobotCommands.nameOf(RobotCommands.getSound));
  Future<RobotSendResult> sendGetIr() =>
      sendRaw(RobotCommands.cmdGetIr(), label: RobotCommands.nameOf(RobotCommands.getIr));
  Future<RobotSendResult> sendMoveForward(int ms) =>
      sendRaw(RobotCommands.cmdMoveForward(ms), label: RobotCommands.nameOf(RobotCommands.moveForward));
  Future<RobotSendResult> sendMoveBackward(int ms) =>
      sendRaw(RobotCommands.cmdMoveBackward(ms), label: RobotCommands.nameOf(RobotCommands.moveBackward));
  Future<RobotSendResult> sendTurnLeft(int deg) =>
      sendRaw(RobotCommands.cmdTurnLeft(deg), label: RobotCommands.nameOf(RobotCommands.turnLeft));
  Future<RobotSendResult> sendTurnRight(int deg) =>
      sendRaw(RobotCommands.cmdTurnRight(deg), label: RobotCommands.nameOf(RobotCommands.turnRight));
  Future<RobotSendResult> sendMoveToSound(int ms) =>
      sendRaw(RobotCommands.cmdMoveToSound(ms), label: RobotCommands.nameOf(RobotCommands.moveToSound));

  // ---------------------------------------------------------------------------

  /// UUID 字节序无关比较（Android 可能以蓝牙线序反转上报）
  static bool _sameGuid(Guid a, Guid b) {
    if (a.str128.toLowerCase() == b.str128.toLowerCase()) return true;
    if (a.bytes.length == 16 && b.bytes.length == 16) {
      final rev = a.bytes.reversed.toList();
      for (var i = 0; i < 16; i++) {
        if (rev[i] != b.bytes[i]) return false;
      }
      return true;
    }
    return false;
  }
}
