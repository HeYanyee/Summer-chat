import '../models/period.dart';
import '../models/schedule.dart';
import 'period_predictor.dart';

/// 生成注入 AI 角色设定的日程/经期上下文。
///
/// - 过去日程：已经结束的最近 3 条，按结束时间从近到远；
/// - 未来日程：尚未结束（含进行中）的最近 3 条，按开始时间从近到远；
/// - 经期：若当前处于某个已记录的经期内，返回当前经期；否则返回最近一条
///   未来经期（优先比较已记录的未来经期与预测经期，取开始日期更早者）。
class ScheduleAiContextBuilder {
  static const int _maxScheduleCount = 3;

  static String build({
    required List<Schedule> schedules,
    required List<Period> periods,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();

    final validSchedules = schedules
        .where((schedule) => !schedule.endTime.isBefore(schedule.startTime))
        .toList();
    final past = validSchedules
        .where((schedule) => !schedule.endTime.isAfter(current))
        .toList()
      ..sort((a, b) => b.endTime.compareTo(a.endTime));
    final future = validSchedules
        .where((schedule) => schedule.endTime.isAfter(current))
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    final pastTop = past.take(_maxScheduleCount).toList();
    final futureTop = future.take(_maxScheduleCount).toList();
    final periodLine = _buildPeriodLine(periods, current);

    if (pastTop.isEmpty && futureTop.isEmpty && periodLine == null) {
      return '';
    }

    final buffer = StringBuffer()..writeln('【日程与经期信息】');

    if (pastTop.isNotEmpty || futureTop.isNotEmpty) {
      buffer.writeln('过去最近三条日程：');
      if (pastTop.isEmpty) {
        buffer.writeln('无');
      } else {
        for (final schedule in pastTop) {
          buffer.writeln('- ${_formatSchedule(schedule)}');
        }
      }
      buffer.writeln('未来最近三条日程：');
      if (futureTop.isEmpty) {
        buffer.writeln('无');
      } else {
        for (final schedule in futureTop) {
          buffer.writeln('- ${_formatSchedule(schedule)}');
        }
      }
    }

    if (periodLine != null) {
      buffer.writeln('经期信息：');
      buffer.writeln(periodLine);
    }

    return buffer.toString().trimRight();
  }

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static String _formatDate(DateTime date) =>
      '${date.year}-${_twoDigits(date.month)}-${_twoDigits(date.day)}';

  static String _formatDateTime(DateTime time) =>
      '${_formatDate(time)} ${_twoDigits(time.hour)}:${_twoDigits(time.minute)}';

  static String _formatSchedule(Schedule schedule) {
    final start = schedule.startTime;
    final end = schedule.endTime;
    final sameDay =
        start.year == end.year && start.month == end.month && start.day == end.day;
    final range = sameDay
        ? '${_formatDate(start)} ${_twoDigits(start.hour)}:${_twoDigits(start.minute)}'
            '~${_twoDigits(end.hour)}:${_twoDigits(end.minute)}'
        : '${_formatDateTime(start)} ~ ${_formatDateTime(end)}';

    final title = schedule.title.replaceAll(RegExp(r'\s+'), ' ').trim();
    final content = schedule.content.replaceAll(RegExp(r'\s+'), ' ').trim();
    return '$range 标题：$title${content.isEmpty ? '' : ' 内容：$content'}';
  }

  static String? _buildPeriodLine(List<Period> periods, DateTime now) {
    final today = _dateOnly(now);
    final sorted = periods
        .where((period) => !period.endDate.isBefore(period.startDate))
        .toList()
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    if (sorted.isEmpty) return null;

    // 当前处于某个已记录的经期中：返回当前经期（取最近开始的一条）。
    final currentPeriods =
        sorted.where((period) => period.containsDay(today)).toList();
    if (currentPeriods.isNotEmpty) {
      final period = currentPeriods.last;
      final dayIndex =
          today.difference(_dateOnly(period.startDate)).inDays + 1;
      return '当前经期：${_formatDate(period.startDate)} ~ '
          '${_formatDate(period.endDate)}（第 $dayIndex 天，共 ${period.dayCount} 天）';
    }

    // 已记录的、尚未开始的最近一条经期。
    Period? nextActual;
    for (final period in sorted) {
      if (_dateOnly(period.startDate).isAfter(today)) {
        nextActual = period;
        break;
      }
    }

    final prediction = predictNextPeriod(sorted);
    final predictedUpcoming = prediction != null &&
            !_dateOnly(prediction.endDate).isBefore(today)
        ? prediction
        : null;

    // 已记录的未来经期与预测经期二选一：取开始日期更早的那条；
    // 开始日期相同时优先采用已记录的经期。
    if (nextActual != null &&
        (predictedUpcoming == null ||
            !predictedUpcoming.startDate
                .isBefore(_dateOnly(nextActual.startDate)))) {
      return '下一次经期（已记录）：${_formatDate(nextActual.startDate)} ~ '
          '${_formatDate(nextActual.endDate)}（共 ${nextActual.dayCount} 天）';
    }

    if (predictedUpcoming != null) {
      final start = _dateOnly(predictedUpcoming.startDate);
      if (start.isAfter(today)) {
        return '预测下一次经期：${_formatDate(predictedUpcoming.startDate)} ~ '
            '${_formatDate(predictedUpcoming.endDate)}'
            '（共 ${predictedUpcoming.periodLength} 天）';
      }
      final dayIndex = today.difference(start).inDays + 1;
      return '当前预测经期：${_formatDate(predictedUpcoming.startDate)} ~ '
          '${_formatDate(predictedUpcoming.endDate)}'
          '（第 $dayIndex 天，共 ${predictedUpcoming.periodLength} 天）';
    }

    return null;
  }
}
