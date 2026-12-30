import 'package:isar_plus/isar_plus.dart';

part 'schedule.g.dart';

/// 日程模型：标题、起止时间、内容。
@collection
class Schedule {
  int id;

  late String title;

  /// 日程详细内容，可为空。
  late String content;

  /// 开始时间（本地时间）。
  late DateTime startTime;

  /// 结束时间（本地时间）。
  late DateTime endTime;

  DateTime? createdAt;
  DateTime? updatedAt;

  Schedule({
    this.id = 0,
    required this.title,
    this.content = '',
    required this.startTime,
    required this.endTime,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /// 日程是否与指定日期有交集（跨天日程会覆盖它经过的每一天）。
  bool occursOnDay(DateTime day) {
    final dayStart = DateTime(day.year, day.month, day.day);
    final dayEnd = DateTime(day.year, day.month, day.day + 1);
    return startTime.isBefore(dayEnd) && endTime.isAfter(dayStart);
  }

  Schedule copyWith({
    int? id,
    String? title,
    String? content,
    DateTime? startTime,
    DateTime? endTime,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Schedule(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
