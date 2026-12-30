import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/face_profile.dart';
import '../../services/face_service.dart';
import 'robot_camera_page.dart';

/// 人脸管理页：查看/注册/删除已注册人脸（手机本地）。
///
/// 注册来源：
///  - 相册选图（image_picker）
///  - 机器人实时画面（需已在“机器人管理”连接机器人）
class FaceManagePage extends StatefulWidget {
  const FaceManagePage({super.key});

  @override
  State<FaceManagePage> createState() => _FaceManagePageState();
}

class _FaceManagePageState extends State<FaceManagePage> {
  final FaceService _svc = FaceService.instance;

  @override
  void initState() {
    super.initState();
    _svc.ensureReady();
  }

  Future<void> _addPerson() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => const _AddPersonSheet(),
    );
  }

  Future<void> _showPersonActions(FaceProfile profile) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              title: Text(
                profile.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('已注册 ${profile.sampleCount} 个样本'),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('从相册添加样本'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.videocam_outlined),
              title: const Text('从机器人画面添加样本'),
              onTap: () => Navigator.pop(context, 'robot'),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('删除该人脸', style: TextStyle(color: Colors.red)),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'gallery':
        await _addSampleFromGallery(profile);
        break;
      case 'robot':
        await _addSampleFromRobot(profile);
        break;
      case 'delete':
        await _confirmDelete(profile);
        break;
    }
  }

  Future<void> _confirmDelete(FaceProfile profile) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除人脸'),
        content: Text('确定删除「${profile.name}」的 ${profile.sampleCount} 个样本吗？'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await _svc.deleteProfile(profile.id);
      _snack('已删除「${profile.name}」');
    }
  }

  Future<void> _addSampleFromGallery(FaceProfile profile) async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 92,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final r = await _svc.addSample(profile.id, bytes);
    if (mounted) _snack(r.message, ok: r.ok);
  }

  Future<void> _addSampleFromRobot(FaceProfile profile) async {
    final device = await _findRobotDevice();
    if (!mounted) return;
    if (device == null) {
      _snack('未连接机器人，请先在「机器人管理」连接后再采集');
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RobotCameraPage(device: device, enrollProfileId: profile.id),
      ),
    );
  }

  /// 从已连接设备中找一个机器人（与连接页启发式一致）
  Future<BluetoothDevice?> _findRobotDevice() async {
    final list = FlutterBluePlus.connectedDevices;
    if (list.isEmpty) return null;
    for (final d in list) {
      final name = (d.platformName.isNotEmpty ? d.platformName : d.advName)
          .toLowerCase();
      if (name.contains('esp32') ||
          name.contains('robot') ||
          name.contains('summer') ||
          name.contains('cam')) {
        return d;
      }
    }
    // 兜底：若只有一个已连接设备，视为机器人
    return list.length == 1 ? list.first : null;
  }

  void _snack(String msg, {bool ok = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      duration: const Duration(seconds: 2),
      backgroundColor: ok ? null : Colors.redAccent,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return Scaffold(
      appBar: AppBar(
        title: const Text('人脸管理'),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: '说明',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('人脸识别说明'),
                content: const Text(
                  '识别在本机离线完成（ML Kit）。注册时请正对镜头、光线充足，'
                  '建议为同一个人采集 3~5 张不同角度的样本；摄像头实时画面中，'
                  '绿色框表示命中已注册人脸，黄色框为陌生人/待识别。',
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('知道了'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: _svc.revision,
          builder: (context, _, _) {
            final profiles = _svc.profiles;
            if (profiles.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(Icons.face_retouching_natural,
                        size: 64, color: Colors.grey),
                    const SizedBox(height: 12),
                    const Text('尚未注册人脸',
                        style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _addPerson,
                      icon: const Icon(Icons.add),
                      label: const Text('注册人脸'),
                    ),
                  ],
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: profiles.length + 1,
              itemBuilder: (context, index) {
                if (index == profiles.length) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: OutlinedButton.icon(
                      onPressed: _addPerson,
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('注册新的人脸'),
                    ),
                  );
                }
                final p = profiles[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: ListTile(
                    leading: _avatar(p),
                    title: Text(p.name,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      '样本 ${p.sampleCount} 个 · ${_fmtTime(p.createdAt)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: '删除',
                      onPressed: () => _confirmDelete(p),
                    ),
                    onTap: () => _showPersonActions(p),
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addPerson,
        backgroundColor: primary,
        foregroundColor: Colors.white,
        tooltip: '注册人脸',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _avatar(FaceProfile p) {
    final b64 = p.avatarBase64;
    if (b64 == null || b64.isEmpty) {
      return CircleAvatar(
        radius: 24,
        child: Text(
          p.name.isEmpty ? '?' : String.fromCharCode(p.name.runes.first),
          style: const TextStyle(fontSize: 18),
        ),
      );
    }
    try {
      return CircleAvatar(
        radius: 24,
        backgroundImage: MemoryImage(base64Decode(b64)),
      );
    } catch (_) {
      return const CircleAvatar(
        radius: 24,
        child: Icon(Icons.face),
      );
    }
  }

  String _fmtTime(int ms) {
    final t = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
  }
}

/// “添加人脸”底部弹层：输入姓名后可从相册/机器人画面采集样本
class _AddPersonSheet extends StatefulWidget {
  const _AddPersonSheet();

  @override
  State<_AddPersonSheet> createState() => _AddPersonSheetState();
}

class _AddPersonSheetState extends State<_AddPersonSheet> {
  final TextEditingController _name = TextEditingController();
  final FaceService _svc = FaceService.instance;
  FaceProfile? _person;
  bool _busy = false;

  @override
  void dispose() {
    // 若弹层直接关闭且没采到任何样本，清理空档案
    final p = _person;
    if (p != null && p.sampleCount == 0) {
      _svc.deleteProfile(p.id);
    }
    _name.dispose();
    super.dispose();
  }

  Future<FaceProfile?> _ensurePerson() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      _snack('请先填写姓名');
      return null;
    }
    var p = _person;
    p ??= await _svc.createProfile(name);
    _person = p;
    return p;
  }

  Future<void> _fromGallery() async {
    final p = await _ensurePerson();
    if (p == null || !mounted) return;
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 92,
    );
    if (file == null) return;
    setState(() => _busy = true);
    final bytes = await file.readAsBytes();
    final r = await _svc.addSample(p.id, bytes);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(r.message, ok: r.ok);
  }

  Future<void> _fromRobot() async {
    final p = await _ensurePerson();
    if (p == null || !mounted) return;
    final list = FlutterBluePlus.connectedDevices;
    BluetoothDevice? device;
    if (list.isNotEmpty) {
      for (final d in list) {
        final name = (d.platformName.isNotEmpty ? d.platformName : d.advName)
            .toLowerCase();
        if (name.contains('esp32') ||
            name.contains('robot') ||
            name.contains('summer') ||
            name.contains('cam')) {
          device = d;
          break;
        }
      }
      device ??= list.length == 1 ? list.first : null;
    }
    if (device == null) {
      _snack('未连接机器人，请先在「机器人管理」连接后再采集');
      return;
    }
    final dev = device;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RobotCameraPage(device: dev, enrollProfileId: p.id),
      ),
    );
  }

  void _snack(String msg, {bool ok = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      duration: const Duration(seconds: 2),
      backgroundColor: ok ? null : Colors.redAccent,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text('注册人脸',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            enabled: _person == null, // 档案建立后姓名锁定
            decoration: const InputDecoration(
              labelText: '姓名（如：妈妈）',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onSubmitted: (_) => _fromGallery(),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _fromGallery,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('相册选图'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _fromRobot,
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('机器人画面'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<int>(
            valueListenable: _svc.revision,
            builder: (context, _, _) {
              final n = _person?.sampleCount ?? 0;
              return Text(
                n == 0
                    ? '选择一种方式采集样本；首次注册会自动生成头像'
                    : '已采集 $n 张样本（建议 3~5 张不同角度）',
                style: TextStyle(
                  fontSize: 12,
                  color: n >= 3 ? Colors.green : Colors.grey.shade700,
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy || (_person?.sampleCount ?? 0) == 0
                ? null
                : () {
                    // 校验：有样本才允许保存
                    Navigator.of(context).pop();
                  },
            style: FilledButton.styleFrom(backgroundColor: primary),
            icon: const Icon(Icons.check),
            label: const Text('保存'),
          ),
        ],
      ),
    );
  }
}
