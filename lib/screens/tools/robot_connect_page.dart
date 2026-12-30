import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../utils/robot_ble.dart';

/// 连接机器人（BLE 子页面）：
/// 扫描蓝牙设备列表（仅列出广播机器人服务的设备），点击设备连接。
/// 连接成功后以 `BluetoothDevice` 作为结果 pop 返回。
class RobotConnectPage extends StatefulWidget {
  const RobotConnectPage({super.key});

  @override
  State<RobotConnectPage> createState() => _RobotConnectPageState();
}

class _RobotConnectPageState extends State<RobotConnectPage> {
  final List<ScanResult> _devices = [];
  bool _scanning = false;
  bool _initError = false;
  String? _connectingId; // 正在连接的设备 remoteId（避免重复点击）

  StreamSubscription<List<ScanResult>>? _resultsSub;
  StreamSubscription<bool>? _scanningSub;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    if (!await _ensurePermissions()) {
      if (mounted) setState(() => _initError = true);
      return;
    }
    _listen();
    try {
      await FlutterBluePlus.turnOn();
      await _startScan();
    } catch (e) {
      debugPrint('BLE 初始化失败: $e');
      if (mounted) setState(() => _initError = true);
    }
  }

  /// 请求蓝牙权限（Android 12+ 需 BLUETOOTH_SCAN/CONNECT）
  Future<bool> _ensurePermissions() async {
    try {
      if (!Platform.isAndroid) return true;
      final scan = await Permission.bluetoothScan.request();
      final connect = await Permission.bluetoothConnect.request();
      return scan.isGranted && connect.isGranted;
    } catch (e) {
      debugPrint('蓝牙权限请求失败: $e');
      return false;
    }
  }

  void _listen() {
    _scanningSub = FlutterBluePlus.isScanning.listen((s) {
      if (mounted) setState(() => _scanning = s);
    });
    _resultsSub = FlutterBluePlus.scanResults.listen((results) {
      if (!mounted) return;
      setState(() {
        for (final r in results) {
          final i = _devices
              .indexWhere((d) => d.device.remoteId == r.device.remoteId);
          if (i >= 0) {
            _devices[i] = r;
          } else {
            _devices.add(r);
          }
        }
      });
    });
  }

  Future<void> _startScan() async {
    setState(() {
      _devices.clear();
      _initError = false;
    });
    try {
      // 全量扫描（不做原生服务 UUID 过滤：部分设备把服务 UUID 放在
      // scan response，Android 原生过滤会漏掉；改为扫描后自行识别）
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 10),
      );
    } catch (e) {
      debugPrint('启动扫描失败: $e');
      if (mounted) setState(() => _initError = true);
    }
  }

  Future<void> _connect(ScanResult result) async {
    final device = result.device;
    final id = device.remoteId.str;
    if (_connectingId != null) return;
    setState(() => _connectingId = id);
    try {
      await FlutterBluePlus.stopScan();
      await device.connect(timeout: const Duration(seconds: 15));
      if (!mounted) return;
      Navigator.pop(context, device); // 连接成功，返回设备
    } catch (e) {
      debugPrint('连接失败: $e');
      if (!mounted) return;
      setState(() => _connectingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('连接失败: $e')),
      );
    }
  }

  @override
  void dispose() {
    _resultsSub?.cancel();
    _scanningSub?.cancel();
    FlutterBluePlus.stopScan();
    super.dispose();
  }

  String _deviceName(ScanResult result) {
    final n = result.advertisementData.advName;
    if (n.isNotEmpty) return n;
    return result.device.platformName.isNotEmpty
        ? result.device.platformName
        : '未知设备';
  }

  /// 是否为机器人设备：宽松匹配——
  /// 设备名含 esp32/s3/cam/summer/机器人名，或广播服务含机器人服务 UUID。
  bool _looksLikeRobot(ScanResult result) {
    final name = _deviceName(result).toLowerCase();
    final advLower = result.advertisementData.advName.toLowerCase();
    final serviceLower = robotServiceGuid.str.toLowerCase();
    final hasRobotService = result.advertisementData.serviceUuids
        .any((g) => g.str.toLowerCase().contains(serviceLower));
    return name.contains('esp32') ||
        name.contains('summer') ||
        advLower.contains('esp32') ||
        name.contains(robotDeviceName.toLowerCase()) ||
        hasRobotService;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('连接机器人'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  Icon(
                    _scanning ? Icons.bluetooth_searching : Icons.bluetooth,
                    color: Theme.of(context).primaryColor,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _scanning
                        ? '正在扫描机器人设备...'
                        : '扫描完成（点击设备连接）',
                    style: const TextStyle(fontSize: 14),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: '重新扫描',
                    icon: const Icon(Icons.refresh),
                    onPressed: _startScan,
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_initError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bluetooth_disabled,
                size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            const Text('无法访问蓝牙，请检查权限与蓝牙开关',
                style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _init, child: const Text('重试')),
          ],
        ),
      );
    }

    if (_devices.isEmpty) {
      return Center(
        child: Text(
          _scanning
              ? '正在扫描...'
              : '未发现蓝牙设备\n请确认机器人已开机广播，并靠近手机',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _devices.length,
      itemBuilder: (context, index) {
        final result = _devices[index];
        final device = result.device;
        final id = device.remoteId.str;
        final connecting = _connectingId == id;
        final isRobot = _looksLikeRobot(result);

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: ListTile(
            tileColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            leading: Icon(
              isRobot ? Icons.smart_toy : Icons.devices_other,
              color: isRobot ? Colors.green : Colors.grey,
            ),
            title: Text(
              _deviceName(result),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
            subtitle: Text(
              '$id\n信号: ${result.rssi} dBm',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            trailing: connecting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Icon(Icons.link, color: Colors.grey),
            onTap: connecting ? null : () => _connect(result),
          ),
        );
      },
    );
  }
}
