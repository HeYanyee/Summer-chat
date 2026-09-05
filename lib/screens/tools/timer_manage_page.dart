import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/chat_session.dart';
import '../../services/notification_service.dart';
import '../../services/storage_service.dart';
import '../../services/timer_service.dart';
import '../../utils/constants.dart';

/// 定时器管理页：查看 AI 设置的所有定时器（触发时间、剩余时间、
/// 消息内容、所属会话），支持取消。
class TimerManagePage extends StatefulWidget {
  const TimerManagePage({super.key});

  @override
  State<TimerManagePage> createState() => _TimerManagePageState();
}

class _TimerManagePageState extends State<TimerManagePage> {
  /// 每秒刷新剩余时间
  Timer? _ticker;

  /// 系统已注册的定时通知数（验证 zonedSchedule 注册成功）
  int _systemPendingCount = 0;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _loadPendingCount();
    // 定时器增删后刷新系统注册数
    TimerService().revision.addListener(_loadPendingCount);
  }

  Future<void> _loadPendingCount() async {
    final count = await NotificationService().pendingCount();
    if (mounted) setState(() => _systemPendingCount = count);
  }

  @override
  void dispose() {
    TimerService().revision.removeListener(_loadPendingCount);
    _ticker?.cancel();
    super.dispose();
  }

  /// 格式化剩余时间
  String _formatRemaining(DateTime triggerAt) {
    final diff = triggerAt.difference(DateTime.now());
    if (diff <= Duration.zero) return '即将触发...';
    if (diff.inDays > 0) {
      return '${diff.inDays}天 ${diff.inHours % 24}小时 ${diff.inMinutes % 60}分';
    }
    if (diff.inHours > 0) {
      return '${diff.inHours}小时 ${diff.inMinutes % 60}分 ${diff.inSeconds % 60}秒';
    }
    if (diff.inMinutes > 0) {
      return '${diff.inMinutes}分 ${diff.inSeconds % 60}秒';
    }
    return '${diff.inSeconds}秒';
  }

  void _cancelTimer(TimerScheduleInfo info) {
    TimerService().cancelTimer(info.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('定时器已取消')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('定时器管理'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 系统已注册的定时通知数（验证系统级调度是否成功注册）
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  Icon(Icons.notifications_active_outlined,
                      size: 14, color: Colors.grey.shade600),
                  const SizedBox(width: 6),
                  Text(
                    '系统已注册定时通知: $_systemPendingCount 条',
                    style:
                        TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            // 监听 revision：新增/取消/触发时自动刷新
            Expanded(
              child: ValueListenableBuilder<int>(
                valueListenable: TimerService().revision,
                builder: (context, _, _) {
                  final schedules = TimerService().schedules;
                  if (schedules.isEmpty) {
                    return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_off, size: 56, color: Colors.grey),
                    SizedBox(height: 12),
                    Text(
                      '暂无已设置的定时器',
                      style: TextStyle(color: Colors.grey, fontSize: 15),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '让 AI 使用 set_timer 工具设置定时提醒',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 12),
              itemCount: schedules.length,
              itemBuilder: (context, index) {
                final info = schedules[index];
                return _buildTimerTile(info);
              },
            );
              },
            ),
          ),
        ],
      ),
    ),
  );
  }

  Widget _buildTimerTile(TimerScheduleInfo info) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        tileColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: const Icon(Icons.alarm, color: AppColors.primary),
        title: Text(
          info.message,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(Icons.schedule, size: 12, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  '触发: ${DateFormat('MM-dd HH:mm:ss').format(info.triggerAt)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '剩余: ${_formatRemaining(info.triggerAt)}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 2),
            FutureBuilder<ChatSession?>(
              future: IsarStorageService.getSession(info.sessionId),
              builder: (context, snapshot) {
                final session = snapshot.data;
                final title = session?.title;
                return Text(
                  '会话: ${title ?? '(已删除)'}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                );
              },
            ),
          ],
        ),
        trailing: IconButton(
          tooltip: '取消定时器',
          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
          onPressed: () => _cancelTimer(info),
        ),
      ),
    );
  }
}
