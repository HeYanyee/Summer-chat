import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../../services/robot_command_service.dart';
import '../../utils/robot_commands.dart';

/// 机器人命令控制面板（作为底部弹层展示）。
///
/// 挂载期间与摄像头页共用 RobotCommandService（引用计数），
/// 应答（姿态/声源/红外/执行结果）实时显示在最下方。
class RobotCommandPanel extends StatefulWidget {
  final BluetoothDevice device;

  const RobotCommandPanel({super.key, required this.device});

  @override
  State<RobotCommandPanel> createState() => _RobotCommandPanelState();
}

class _RobotCommandPanelState extends State<RobotCommandPanel> {
  final RobotCommandService _svc = RobotCommandService.instance;
  bool _loading = true;
  bool _cmdOk = false;
  String _attachMsg = '';

  @override
  void initState() {
    super.initState();
    _attach();
  }

  Future<void> _attach() async {
    final res = await _svc.attach(widget.device);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _cmdOk = res.ok && res.cmdAvailable;
      _attachMsg = res.ok ? res.msg : '连接失败：${res.msg}';
    });
  }

  @override
  void dispose() {
    _svc.detach(widget.device);
    super.dispose();
  }

  void _snack(String msg, {bool err = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      duration: const Duration(seconds: 2),
      backgroundColor: err ? Colors.redAccent : null,
    ));
  }

  Future<void> _run(Future<RobotSendResult> Function() act) async {
    final r = await act();
    _snack(r.msg, err: !r.ok);
  }

  /// 秒数输入（运动类命令），返回毫秒
  Future<int?> _askDuration(String title, String hint) async {
    final ctrl = TextEditingController(text: '2');
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: InputDecoration(
            labelText: '持续时间（秒，0.1~60）',
            helperText: hint,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx, double.tryParse(ctrl.text.trim()));
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (v == null || !v.isFinite) return null;
    return (v * 1000).round().clamp(100, 60000);
  }

  /// 角度输入（转向类命令），返回度
  Future<int?> _askDegrees(String title) async {
    final ctrl = TextEditingController(text: '90');
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: '角度（度，1~360）',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx, int.tryParse(ctrl.text.trim()));
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (v == null) return null;
    return v.clamp(1, 360);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: [
                const Icon(Icons.gamepad_outlined, size: 22),
                const SizedBox(width: 8),
                const Text('机器人命令控制',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                  tooltip: '关闭',
                ),
              ],
            ),
            Text(
              widget.device.platformName.isNotEmpty
                  ? widget.device.platformName
                  : widget.device.remoteId.str,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const Divider(height: 16),

            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (!_cmdOk)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '固件尚未实现命令特征（0xFFE2）：以下命令不可用。\n'
                  '请按 docs/robot_command_protocol.md 升级固件后重试；视频查看不受影响。\n$_attachMsg',
                  style: const TextStyle(fontSize: 12, color: Colors.orange),
                ),
              )
            else ...[
              _sectionTitle('视频'),
              _buttonRow([
                ('开始推流', () => _run(_svc.sendStartVideo)),
                ('停止推流', () => _run(_svc.sendStopVideo)),
                ('单帧拍照', () => _run(_svc.sendSnap)),
              ]),
              _sectionTitle('状态查询'),
              _buttonRow([
                ('姿态信息', () => _run(_svc.sendGetPose)),
                ('声源信息', () => _run(_svc.sendGetSound)),
                ('红外传感器', () => _run(_svc.sendGetIr)),
              ]),
              _sectionTitle('运动'),
              _buttonRow([
                ('前进', () async {
                  final ms = await _askDuration('前进', '向前行驶指定秒数');
                  if (ms != null) await _run(() => _svc.sendMoveForward(ms));
                }),
                ('后退', () async {
                  final ms = await _askDuration('后退', '向后行驶指定秒数');
                  if (ms != null) await _run(() => _svc.sendMoveBackward(ms));
                }),
                ('向声源移动', () async {
                  final ms = await _askDuration('向声源移动', '朝声源方向行驶指定秒数');
                  if (ms != null) await _run(() => _svc.sendMoveToSound(ms));
                }),
              ]),
              _buttonRow([
                ('左转', () async {
                  final deg = await _askDegrees('向左转');
                  if (deg != null) await _run(() => _svc.sendTurnLeft(deg));
                }),
                ('右转', () async {
                  final deg = await _askDegrees('向右转');
                  if (deg != null) await _run(() => _svc.sendTurnRight(deg));
                }),
              ]),
            ],

            const SizedBox(height: 12),
            // 最近应答
            ValueListenableBuilder<RobotReply?>(
              valueListenable: _svc.lastReply,
              builder: (context, reply, _) {
                return Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    reply == null
                        ? '最近应答：—（发送命令后在此显示）'
                        : '最近应答：${reply.summarize()}',
                    style: const TextStyle(fontSize: 12),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String t) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: Text(t,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black54)),
      );

  Widget _buttonRow(List<(String, VoidCallback)> items) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final (label, onTap) in items)
          FilledButton.tonal(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            ),
            child: Text(label, style: const TextStyle(fontSize: 13)),
          ),
      ],
    );
  }
}
