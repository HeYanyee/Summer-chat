import 'dart:math' as math;

import '../models/period.dart';

/// 根据历史经期记录得到的下一次经期预测。
class PeriodPrediction {
  final DateTime startDate;
  final DateTime endDate;

  /// 估算的月经周期（两次经期开始日期之间的天数）。
  final int cycleLength;

  /// 预计本次经期的天数。
  final int periodLength;

  /// 用于预测的历史经期记录条数。
  final int basedOnPeriodCount;

  /// 用于估算经期天数的最近记录条数（最多 5 条）。
  final int periodLengthSampleCount;

  /// 是否因为缺少有效周期数据而使用了默认的 28 天周期。
  final bool usedDefaultCycle;

  const PeriodPrediction({
    required this.startDate,
    required this.endDate,
    required this.cycleLength,
    required this.periodLength,
    required this.basedOnPeriodCount,
    required this.periodLengthSampleCount,
    required this.usedDefaultCycle,
  });

  bool containsDay(DateTime day) {
    final target = DateTime(day.year, day.month, day.day);
    return !target.isBefore(startDate) && !target.isAfter(endDate);
  }
}

/// 根据历史经期记录预测下一次经期。
///
/// - 预测开始日期：最近一次经期的开始日期 + 平均周期；
/// - 平均周期：相邻经期开始日期的间隔平均值，只采纳 15~60 天的合理周期；
///   没有可用的周期数据（例如只记录了一次经期）时按 28 天估算；
/// - 预测经期长度：最近最多 5 次经期天数的平均值（四舍五入，至少 1 天），
///   避免很久以前的经期记录影响当前预测。
PeriodPrediction? predictNextPeriod(List<Period> periods) {
  final normalized = <Period>[];
  for (final period in periods) {
    final start = DateTime(
      period.startDate.year,
      period.startDate.month,
      period.startDate.day,
    );
    final end = DateTime(
      period.endDate.year,
      period.endDate.month,
      period.endDate.day,
    );
    if (end.isBefore(start)) continue;
    normalized.add(period.copyWith(startDate: start, endDate: end));
  }
  if (normalized.isEmpty) return null;

  normalized.sort((a, b) => a.startDate.compareTo(b.startDate));

  final cycles = <int>[];
  for (var i = 1; i < normalized.length; i++) {
    final days = normalized[i].startDate
        .difference(normalized[i - 1].startDate)
        .inDays;
    if (days >= 15 && days <= 60) {
      cycles.add(days);
    }
  }

  final usedDefaultCycle = cycles.isEmpty;
  final cycleLength = usedDefaultCycle
      ? 28
      : (cycles.reduce((a, b) => a + b) / cycles.length).round();

  final recentPeriods = normalized.length > 5
      ? normalized.sublist(normalized.length - 5)
      : normalized;
  final totalDays = recentPeriods.fold<int>(0, (sum, p) => sum + p.dayCount);
  final periodLength =
      math.max(1, (totalDays / recentPeriods.length).round());

  final lastStart = normalized.last.startDate;
  final nextStart =
      DateTime(lastStart.year, lastStart.month, lastStart.day + cycleLength);
  final nextEnd =
      DateTime(nextStart.year, nextStart.month, nextStart.day + periodLength - 1);

  return PeriodPrediction(
    startDate: nextStart,
    endDate: nextEnd,
    cycleLength: cycleLength,
    periodLength: periodLength,
    basedOnPeriodCount: normalized.length,
    periodLengthSampleCount: recentPeriods.length,
    usedDefaultCycle: usedDefaultCycle,
  );
}
