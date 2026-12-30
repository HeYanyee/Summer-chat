import '../models/schedule.dart';
import '../services/storage_service.dart';

/// 供 AI 调用的日程管理工具实现。
///
/// 支持 create / update / delete / list。
class ScheduleToolService {
  Future<String> handleScheduleRequest(Map<String, dynamic> args) async {
    final action = (args['action']?.toString() ?? '').trim().toLowerCase();
    switch (action) {
      case 'create':
      case 'add':
      case 'new':
        return _create(args);
      case 'update':
      case 'edit':
      case 'modify':
        return _update(args);
      case 'delete':
      case 'remove':
        return _delete(args);
      case 'list':
      case 'query':
      case 'get':
        return _list(args);
      default:
        return '不支持的 action: "$action"。可用操作：create（创建）、update（修改）、delete（删除）、list（查询）。';
    }
  }

  static String? _stringArg(Map<String, dynamic> args, List<String> keys) {
    for (final key in keys) {
      final value = args[key];
      if (value != null) return value.toString();
    }
    return null;
  }

  static int? _intArg(Map<String, dynamic> args, List<String> keys) {
    for (final key in keys) {
      final value = args[key];
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) {
        final parsed = int.tryParse(value.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  /// 解析 `YYYY-MM-DD HH:MM`、ISO 8601 等常见本地时间格式。
  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    var text = value.toString().trim();
    if (text.isEmpty) return null;
    text = text
        .replaceAll('/', '-')
        .replaceAll('年', '-')
        .replaceAll('月', '-')
        .replaceAll('日', '')
        .replaceAll('T', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    final parsed = DateTime.tryParse(text.replaceFirst(' ', 'T'));
    if (parsed == null) return null;
    return parsed.isUtc ? parsed.toLocal() : parsed;
  }

  static DateTime? _parseDateOnly(dynamic value) {
    final parsed = _parseDateTime(value);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');

  static String _formatDate(DateTime date) =>
      '${date.year}-${_twoDigits(date.month)}-${_twoDigits(date.day)}';

  static String _formatTime(DateTime date) =>
      '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';

  static String _formatRange(Schedule schedule) {
    final start = schedule.startTime;
    final end = schedule.endTime;
    final sameDay =
        start.year == end.year && start.month == end.month && start.day == end.day;
    if (sameDay) {
      return '${_formatDate(start)} ${_formatTime(start)}~${_formatTime(end)}';
    }
    return '${_formatDate(start)} ${_formatTime(start)} ~ '
        '${_formatDate(end)} ${_formatTime(end)}';
  }

  static String _formatSchedule(Schedule schedule) {
    final content = schedule.content.trim();
    return 'ID: ${schedule.id} | ${_formatRange(schedule)} | 标题：${schedule.title}'
        '${content.isEmpty ? '' : ' | 内容：$content'}';
  }

  Future<String> _create(Map<String, dynamic> args) async {
    final title = _stringArg(args, ['title'])?.trim() ?? '';
    if (title.isEmpty) {
      return '创建失败：title 不能为空。';
    }

    final startText = _stringArg(args, ['start_time', 'startTime']);
    final endText = _stringArg(args, ['end_time', 'endTime']);
    final start = _parseDateTime(startText);
    final end = _parseDateTime(endText);
    if (start == null || end == null) {
      return '创建失败：start_time 和 end_time 必须是有效的日期时间，格式如 "2026-12-27 09:00"。';
    }
    if (!end.isAfter(start)) {
      return '创建失败：结束时间必须晚于开始时间。';
    }

    final content = _stringArg(args, ['content'])?.trim() ?? '';
    final schedule = Schedule(
      title: title,
      content: content,
      startTime: start,
      endTime: end,
    );
    await IsarStorageService.saveSchedule(schedule);
    return '日程创建成功（ID: ${schedule.id}）\n${_formatSchedule(schedule)}';
  }

  Future<String> _update(Map<String, dynamic> args) async {
    final id = _intArg(args, ['id', 'schedule_id', 'scheduleId']);
    if (id == null) {
      return '修改失败：缺少有效的日程 id。可先调用 action=list 查询日程 ID。';
    }

    final schedule = await IsarStorageService.getSchedule(id);
    if (schedule == null) {
      return '修改失败：未找到 ID 为 $id 的日程。';
    }

    var changed = false;

    final titleText = _stringArg(args, ['title']);
    if (titleText != null) {
      final title = titleText.trim();
      if (title.isEmpty) {
        return '修改失败：title 不能为空。';
      }
      schedule.title = title;
      changed = true;
    }

    if (args['content'] != null) {
      schedule.content = args['content'].toString().trim();
      changed = true;
    }

    final startText = _stringArg(args, ['start_time', 'startTime']);
    if (startText != null) {
      final start = _parseDateTime(startText);
      if (start == null) {
        return '修改失败：start_time 格式无效，格式如 "2026-12-27 09:00"。';
      }
      schedule.startTime = start;
      changed = true;
    }

    final endText = _stringArg(args, ['end_time', 'endTime']);
    if (endText != null) {
      final end = _parseDateTime(endText);
      if (end == null) {
        return '修改失败：end_time 格式无效，格式如 "2026-12-27 10:00"。';
      }
      schedule.endTime = end;
      changed = true;
    }

    if (!changed) {
      return '修改失败：没有提供需要修改的字段（title、content、start_time、end_time）。';
    }
    if (!schedule.endTime.isAfter(schedule.startTime)) {
      return '修改失败：结束时间必须晚于开始时间。';
    }

    await IsarStorageService.saveSchedule(schedule);
    return '日程修改成功\n${_formatSchedule(schedule)}';
  }

  Future<String> _delete(Map<String, dynamic> args) async {
    final id = _intArg(args, ['id', 'schedule_id', 'scheduleId']);
    if (id == null) {
      return '删除失败：缺少有效的日程 id。可先调用 action=list 查询日程 ID。';
    }
    final schedule = await IsarStorageService.getSchedule(id);
    if (schedule == null) {
      return '删除失败：未找到 ID 为 $id 的日程。';
    }

    await IsarStorageService.deleteSchedule(id);
    return '日程已删除：${_formatSchedule(schedule)}';
  }

  Future<String> _list(Map<String, dynamic> args) async {
    final fromText = _stringArg(args, ['start_date', 'startDate']);
    final toText = _stringArg(args, ['end_date', 'endDate']);
    final from = _parseDateOnly(fromText);
    final to = _parseDateOnly(toText);
    if (fromText != null && fromText.trim().isNotEmpty && from == null) {
      return '查询失败：start_date 格式无效，应为 YYYY-MM-DD。';
    }
    if (toText != null && toText.trim().isNotEmpty && to == null) {
      return '查询失败：end_date 格式无效，应为 YYYY-MM-DD。';
    }
    if (from != null && to != null && to.isBefore(from)) {
      return '查询失败：end_date 不能早于 start_date。';
    }

    var schedules = await IsarStorageService.getAllSchedules();
    if (from != null) {
      schedules = schedules
          .where((schedule) => schedule.endTime.isAfter(from))
          .toList();
    }
    if (to != null) {
      final toExclusive = DateTime(to.year, to.month, to.day + 1);
      schedules = schedules
          .where((schedule) => schedule.startTime.isBefore(toExclusive))
          .toList();
    }

    if (schedules.isEmpty) {
      return '没有符合条件的日程。';
    }

    final buffer = StringBuffer()
      ..writeln('共 ${schedules.length} 条日程：');
    for (final schedule in schedules) {
      buffer.writeln('- ${_formatSchedule(schedule)}');
    }
    return buffer.toString().trimRight();
  }
}
