import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

/// 定时器服务：AI 通过 `set_timer` 工具设置的定时器在此统一调度。
///
/// - 到期后向【设置时所在的会话】插入一条 assistant 消息（AI 主动发言）；
/// - 通过 [onTimerFired]（携带会话 id）通知会话页面刷新；
/// - **跨重启持久化**：待触发的定时器记录写入
///   `timer_schedules.json`（文档目录），App 启动时调用 [initialize]
///   恢复调度；启动时已过期但在过期窗口内的定时器会补发，
///   超过窗口则丢弃。
class TimerService {
  static final TimerService _instance = TimerService._internal();
  factory TimerService() => _instance;
  TimerService._internal();

  static const String _fileName = 'timer_schedules.json';

  /// 启动时已过期定时器的补发窗口（超过该时长直接丢弃）
  static const Duration _missedWindow = Duration(hours: 24);

  late String _filePath;
  bool _initialized = false;

  /// 定时器触发事件（携带会话 id），供页面监听后刷新消息
  final StreamController<int> _firedController =
      StreamController<int>.broadcast();

  Stream<int> get onTimerFired => _firedController.stream;

  /// 集合版本号：定时器新增/触发/取消时自增，供管理页监听刷新
  final ValueNotifier<int> revision = ValueNotifier(0);

  /// 当前全部已调度定时器（按触发时间排序）
  List<TimerScheduleInfo> get schedules {
    final list = _records.values
        .map((r) => TimerScheduleInfo(
              id: r.id,
              sessionId: r.sessionId,
              message: r.message,
              triggerAt: r.triggerAt,
            ))
        .toList()
      ..sort((a, b) => a.triggerAt.compareTo(b.triggerAt));
    return list;
  }

  /// 定时器 id -> Timer（用于取消）
  final Map<String, Timer> _timers = {};

  /// 定时器 id -> 所属会话 id（用于按会话取消）
  final Map<String, int> _timerSessionIds = {};

  /// 全部已调度记录（含未触发），用于持久化
  final Map<String, _TimerRecord> _records = {};

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    final dir = await getApplicationDocumentsDirectory();
    _filePath = '${dir.path}/$_fileName';
    _initialized = true;
  }

  /// 初始化并恢复持久化的定时器（App 启动时调用一次）
  Future<void> initialize() async {
    await _ensureInitialized();
    await _restoreSchedules();
  }

  /// 设置定时器：延时后向 [sessionId] 会话插入一条 assistant 消息，
  /// 并调度一条系统级通知（应用后台/进程被杀也能触发）。
  /// 记录会持久化，支持跨重启；返回给 AI 的确认/错误信息。
  Future<String> setTimer({
    required int sessionId,
    required String message,
    required Duration delay,
  }) async {
    if (delay <= Duration.zero) {
      return '定时器设置失败：延时必须大于 0 秒，请检查 delay_seconds / delay_minutes 参数';
    }
    if (message.trim().isEmpty) {
      return '定时器设置失败：缺少要发送的消息内容（message 参数）';
    }
    await _ensureInitialized();

    final id = 'timer_${DateTime.now().microsecondsSinceEpoch}';
    final triggerAt = DateTime.now().add(delay);
    final record = _TimerRecord(
      id: id,
      sessionId: sessionId,
      message: message.trim(),
      triggerAt: triggerAt,
    );
    _records[id] = record;
    _timerSessionIds[id] = sessionId;
    _timers[id] = Timer(delay, () => _fire(id));

    // 调度系统级通知（AlarmManager）：引擎存活时由 Timer 到点后取消，
    // 进程被杀/后台冻结时由系统在 triggerAt 触发通知兜底
    await _scheduleSystemNotification(record, triggerAt);

    await _persist();
    revision.value++;

    debugPrint('定时器已设置: $id, 会话: $sessionId, 延时: ${delay.inSeconds}s');
    return '定时器已设置成功（ID: $id），将在 ${delay.inSeconds} 秒后'
        '向当前会话主动发送消息：「${record.message}」';
  }

  /// 调度系统级通知（标题为角色名，内容为消息；payload 携带定时器信息）
  Future<void> _scheduleSystemNotification(
    _TimerRecord record,
    DateTime triggerAt,
  ) async {
    try {
      final session = await IsarStorageService.getSession(record.sessionId);
      final roleName = _resolveRoleName(session);
      final payload = jsonEncode({
        'timerId': record.id,
        'sessionId': record.sessionId,
        'message': record.message,
      });
      await NotificationService().zonedScheduleReminder(
        id: _notificationIdOf(record.id),
        title: '来自 $roleName',
        body: record.message,
        triggerAt: triggerAt,
        payload: payload,
      );
    } catch (e) {
      debugPrint('调度系统通知失败: $e');
    }
  }

  /// 从定时器 id 生成稳定且唯一的通知 id（32 位整数）
  int _notificationIdOf(String timerId) {
    final micros = timerId.split('_').last;
    final parsed = int.tryParse(micros) ?? timerId.hashCode;
    return parsed % 0x7FFFFFFF;
  }

  /// 角色名：优先会话的 character 字段（角色会话），其次会话标题
  String _resolveRoleName(ChatSession? session) {
    if (session != null) {
      final character = session.character;
      if (character != null && character.isNotEmpty) {
        return character;
      }
      final title = session.title;
      if (title.isNotEmpty) return title;
    }
    return 'AI';
  }

  /// 到期触发：移除记录并插入消息。
  /// 通知统一由系统级 zonedSchedule 负责（任何场景仅一条通知），
  /// 这里不再发即时通知，避免与系统通知重复。
  void _fire(String id) {
    _timers.remove(id);
    _timerSessionIds.remove(id);
    final record = _records.remove(id);
    if (record == null) return;
    _persist();
    revision.value++;
    _deliverMessage(sessionId: record.sessionId, message: record.message);
  }

  /// 从持久化存储恢复未触发的定时器
  Future<void> _restoreSchedules() async {
    try {
      final file = File(_filePath);
      if (!await file.exists()) return;
      final content = await file.readAsString();
      if (content.trim().isEmpty) return;

      final list = jsonDecode(content) as List<dynamic>;
      final now = DateTime.now();
      int restored = 0;
      int missed = 0;
      for (final item in list) {
        final id = item['id'] as String?;
        final sessionId = item['sessionId'] as int?;
        final message = item['message'] as String?;
        final triggerAt = DateTime.tryParse(item['triggerAt'] as String? ?? '');
        if (id == null || sessionId == null || message == null || triggerAt == null) {
          continue;
        }
        final record = _TimerRecord(
          id: id,
          sessionId: sessionId,
          message: message,
          triggerAt: triggerAt,
        );
        final delay = triggerAt.difference(now);
        if (delay > Duration.zero) {
          // 未到触发时间：正常恢复
          _records[id] = record;
          _timerSessionIds[id] = sessionId;
          _timers[id] = Timer(delay, () => _fire(id));
          // Dart Timer cannot survive a killed process; restore the OS alarm too.
          await _scheduleSystemNotification(record, triggerAt);
          restored++;
        } else if (delay > -_missedWindow) {
          // 已过期但在补发窗口内：立即补发
          _records[id] = record;
          _timerSessionIds[id] = sessionId;
          _timers[id] = Timer(Duration.zero, () => _fire(id));
          missed++;
        } else {
          // 过期太久：丢弃
          debugPrint('定时器已过期过久，丢弃: $id');
        }
      }
      debugPrint('定时器恢复完成: 恢复 $restored 个, 补发 $missed 个');
    } catch (e) {
      debugPrint('恢复定时器失败: $e');
    }
  }

  /// 持久化全部记录到 JSON
  Future<void> _persist() async {
    try {
      final file = File(_filePath);
      final list = _records.values.map((r) => r.toJson()).toList();
      await file.writeAsString(jsonEncode(list));
    } catch (e) {
      debugPrint('保存定时器记录失败: $e');
    }
  }

  /// 到期投递：向会话插入 assistant 消息并通知 UI。
  /// 系统通知由 zonedSchedule 统一负责（见 _scheduleSystemNotification），
  /// 此处不再发送即时通知，避免同一消息出现两条通知。
  Future<void> _deliverMessage({
    required int sessionId,
    required String message,
  }) async {
    try {
      final msg = ChatMessage(DateTime.now().microsecondsSinceEpoch)
        ..sessionId = sessionId
        ..role = 'assistant'
        ..content = message
        ..timestamp = DateTime.now();
      await IsarStorageService.saveMessage(msg);
      if (!_firedController.isClosed) {
        _firedController.add(sessionId);
      }
      debugPrint('定时器触发：已向会话 $sessionId 发送消息');
    } catch (e) {
      debugPrint('定时器消息发送失败: $e');
    }
  }

  /// 取消指定定时器（同步移除持久化记录与系统级通知）
  void cancelTimer(String id) {
    _timers.remove(id)?.cancel();
    _timerSessionIds.remove(id);
    if (_records.remove(id) != null) {
      try {
        NotificationService().cancelReminder(_notificationIdOf(id));
      } catch (e) {
        debugPrint('取消系统通知失败(可忽略): $e');
      }
      _persist();
      revision.value++;
    }
  }

  /// 取消某个会话的所有定时器（例如会话删除时）
  void cancelTimersForSession(int sessionId) {
    final ids = _timerSessionIds.entries
        .where((entry) => entry.value == sessionId)
        .map((entry) => entry.key)
        .toList();
    for (final id in ids) {
      cancelTimer(id);
    }
  }

  /// 当前活跃的定时器数量
  int get activeCount => _timers.length;

  /// 释放资源
  void dispose() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    _timerSessionIds.clear();
    _records.clear();
    _firedController.close();
  }
}

/// 定时器调度记录（持久化单元）
class _TimerRecord {
  final String id;
  final int sessionId;
  final String message;
  final DateTime triggerAt;

  const _TimerRecord({
    required this.id,
    required this.sessionId,
    required this.message,
    required this.triggerAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sessionId': sessionId,
      'message': message,
      'triggerAt': triggerAt.toIso8601String(),
    };
  }
}

/// 定时器调度信息（供管理页展示）
class TimerScheduleInfo {
  final String id;
  final int sessionId;
  final String message;
  final DateTime triggerAt;

  const TimerScheduleInfo({
    required this.id,
    required this.sessionId,
    required this.message,
    required this.triggerAt,
  });
}
