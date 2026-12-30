import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'face_manage_page.dart';
import 'robot_command_panel.dart';
import 'robot_connect_page.dart';
import 'robot_camera_page.dart';

/// 机器人管理页：展示机器人（BLE）连接状态，提供
/// 「连接机器人」入口（扫描并选择设备连接）与断开操作。
class RobotManagePage extends StatefulWidget {
  const RobotManagePage({super.key});

  @override
  State<RobotManagePage> createState() => _RobotManagePageState();
}

class _RobotManagePageState extends State<RobotManagePage> {
  BluetoothDevice? _connected;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  /// 查询当前已连接的设备
  Future<void> _refresh() async {
    final devices = FlutterBluePlus.connectedDevices;
    if (!mounted) return;
    setState(() {
      _connected = devices.isNotEmpty ? devices.first : null;
    });
  }

  /// 打开「连接机器人」子页面
  Future<void> _openConnectPage() async {
    final device = await Navigator.push<BluetoothDevice>(
      context,
      MaterialPageRoute(builder: (_) => const RobotConnectPage()),
    );
    if (!mounted) return;
    // connectedDevices 更新有延迟，稍等后刷新
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    _refresh();
    if (device != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已连接机器人: ${device.platformName}')),
      );
    }
  }

  Future<void> _disconnect() async {
    final device = _connected;
    if (device == null) return;
    try {
      await device.disconnect();
    } catch (e) {
      debugPrint('断开连接失败: $e');
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已断开连接')),
    );
    await Future.delayed(const Duration(milliseconds: 300));
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).primaryColor,
        title: const Text(
          '机器人管理',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        elevation: 0,
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            // 连接状态卡片
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _connected != null
                            ? Icons.smart_toy
                            : Icons.bluetooth_disabled,
                        color: _connected != null
                            ? Colors.green
                            : Colors.grey,
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _connected != null ? '已连接' : '未连接',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (_connected != null)
                            Text(
                              _connected!.platformName.isNotEmpty
                                  ? _connected!.platformName
                                  : _connected!.remoteId.str,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  if (_connected != null) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _disconnect,
                        icon: const Icon(Icons.link_off),
                        label: const Text('断开连接'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // 连接机器人入口
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const Icon(Icons.bluetooth_searching,
                    color: Colors.blue),
                title: const Text(
                  '连接机器人',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                ),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: _openConnectPage,
              ),
            ),
            // 摄像头管理入口（仅机器人已连接时可用）
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Icon(
                  Icons.videocam,
                  color: _connected != null ? Colors.blue : Colors.grey,
                ),
                title: Text(
                  '摄像头管理',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color:
                        _connected != null ? Colors.black87 : Colors.grey,
                  ),
                ),
                subtitle: _connected == null
                    ? const Text('请先连接机器人',
                        style: TextStyle(fontSize: 12, color: Colors.grey))
                    : null,
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: _connected == null
                    ? () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('请先连接机器人')),
                        );
                      }
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                RobotCameraPage(device: _connected!),
                          ),
                        );
                      },
              ),
            ),
            // 人脸管理入口（手机本地人脸注册/识别）
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const Icon(Icons.face_retouching_natural,
                    color: Colors.blue),
                title: const Text(
                  '人脸管理',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                ),
                subtitle: const Text(
                  '注册/删除本地人脸，摄像头画面实时识别',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FaceManagePage()),
                  );
                },
              ),
            ),
            // 命令控制入口（推流开关/传感器查询/运动；需固件 0xFFE2）
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Icon(
                  Icons.gamepad_outlined,
                  color: _connected != null ? Colors.blue : Colors.grey,
                ),
                title: Text(
                  '命令控制',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: _connected != null ? Colors.black87 : Colors.grey,
                  ),
                ),
                subtitle: Text(
                  _connected == null
                      ? '请先连接机器人'
                      : '推流开关 / 姿态 / 声源 / 红外 / 运动',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: _connected == null
                    ? () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('请先连接机器人')),
                        );
                      }
                    : () {
                        showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.white,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                                top: Radius.circular(16)),
                          ),
                          builder: (_) => RobotCommandPanel(device: _connected!),
                        );
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
