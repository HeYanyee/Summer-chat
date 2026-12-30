import 'dart:convert';
import 'dart:typed_data';

/// 手机 → 机器人命令协议（0xFFE2 WRITE，载荷 ≤ 8 字节，兼容默认 MTU-3=20）。
///
/// 编码：首字节 opcode，其后按命令带参（有符号 int16 大端 / 无参为空）。
/// 详细协议见 docs/robot_command_protocol.md。
class RobotCommands {
  RobotCommands._();

  // ---- opcode ----
  static const int startVideo = 0x01; // 持续发送视频帧
  static const int stopVideo = 0x02; // 终止持续发送
  static const int snap = 0x03; // 获取一帧图像
  static const int getPose = 0x04; // 获取姿态信息
  static const int getSound = 0x05; // 获取声源信息
  static const int moveForward = 0x06; // 前进 x 秒
  static const int moveBackward = 0x07; // 后退 x 秒
  static const int turnLeft = 0x08; // 向左转 x 度
  static const int turnRight = 0x09; // 向右转 x 度
  static const int moveToSound = 0x0A; // 向声源方向移动 x 秒
  static const int getIr = 0x0B; // 获取红外传感器信息

  // ---- 编码 ----

  /// 无参命令
  static Uint8List noArg(int opcode) => Uint8List.fromList([opcode]);

  /// 带参命令：参数为毫秒（0..65535，如 前进/后退/向声源）
  static Uint8List u16(int opcode, int value) {
    final ms = value.clamp(0, 65535);
    return Uint8List.fromList([opcode, (ms >> 8) & 0xFF, ms & 0xFF]);
  }

  /// 带参命令：角度（-32768..32767，左转为正/右转为负均可，由固件定义）
  static Uint8List i16(int opcode, int value) {
    final v = value.clamp(-32768, 32767) & 0xFFFF;
    return Uint8List.fromList([opcode, (v >> 8) & 0xFF, v & 0xFF]);
  }

  // ---- 语义封装 ----

  static Uint8List cmdStartVideo() => noArg(startVideo);
  static Uint8List cmdStopVideo() => noArg(stopVideo);
  static Uint8List cmdSnap() => noArg(snap);
  static Uint8List cmdGetPose() => noArg(getPose);
  static Uint8List cmdGetSound() => noArg(getSound);
  static Uint8List cmdGetIr() => noArg(getIr);
  static Uint8List cmdMoveForward(int ms) => u16(moveForward, ms);
  static Uint8List cmdMoveBackward(int ms) => u16(moveBackward, ms);
  static Uint8List cmdTurnLeft(int deg) => i16(turnLeft, deg);
  static Uint8List cmdTurnRight(int deg) => i16(turnRight, deg);
  static Uint8List cmdMoveToSound(int ms) => u16(moveToSound, ms);

  /// opcode → 中文名（日志/UI 提示用）
  static String nameOf(int opcode) {
    switch (opcode) {
      case startVideo:
        return '开始推流';
      case stopVideo:
        return '停止推流';
      case snap:
        return '单帧拍照';
      case getPose:
        return '获取姿态';
      case getSound:
        return '获取声源';
      case moveForward:
        return '前进';
      case moveBackward:
        return '后退';
      case turnLeft:
        return '左转';
      case turnRight:
        return '右转';
      case moveToSound:
        return '向声源移动';
      case getIr:
        return '获取红外';
      default:
        return '未知命令(0x${opcode.toRadixString(16).padLeft(2, '0')})';
    }
  }
}

/// 机器人应答文本（0xFFE1 通知类型 0x02 的 UTF-8 JSON）。
/// 字段宽松：{type, ok, msg?, data:{...}, ts?}；未知字段保留在 raw 里。
class RobotReply {
  final String type; // 如 ack/pose/sound/ir/move/snap
  final bool ok;
  final String? msg;
  final Map<String, dynamic> data;
  final Map<String, dynamic> raw;

  const RobotReply({
    required this.type,
    required this.ok,
    this.msg,
    this.data = const {},
    this.raw = const {},
  });

  factory RobotReply.fromText(String text) {
    Map<String, dynamic> raw = const {};
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) {
        raw = decoded;
      } else if (decoded is Map) {
        raw = Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      // 非 JSON：仍构造一个便于 UI 展示的应答
      return RobotReply(type: 'raw', ok: true, msg: text);
    }
    return RobotReply(
      type: raw['type'] as String? ?? 'unknown',
      ok: (raw['ok'] as bool?) ?? true,
      msg: raw['msg'] as String?,
      data: raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : const {},
      raw: raw,
    );
  }

  /// 生成可读摘要（命令面板/日志显示）
  String summarize() {
    if (type == 'raw') return msg ?? '';
    final sb = StringBuffer();
    sb.write(ok ? '✓' : '✗');
    sb.write(' ');
    sb.write(_typeLabel(type));
    if (msg != null && msg!.isNotEmpty) sb.write('：$msg');
    if (data.isNotEmpty) {
      final pairs = data.entries
          .map((e) => '${e.key}=${e.value}')
          .take(6)
          .join('，');
      if (pairs.isNotEmpty) sb.write('（$pairs）');
    }
    return sb.toString();
  }

  static String _typeLabel(String type) {
    switch (type) {
      case 'ack':
        return '执行结果';
      case 'pose':
        return '姿态';
      case 'sound':
        return '声源';
      case 'ir':
        return '红外';
      case 'move':
        return '移动';
      case 'snap':
        return '拍照';
      default:
        return type;
    }
  }
}
