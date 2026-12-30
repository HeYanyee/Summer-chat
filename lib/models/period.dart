import 'package:isar_plus/isar_plus.dart';

part 'period.g.dart';

/// 经期记录：起止日期都包含在经期内（按自然日计算，date-only）。
@collection
class Period {
  int id;

  late DateTime startDate;

  late DateTime endDate;

  DateTime? createdAt;
  DateTime? updatedAt;

  Period({
    this.id = 0,
    required this.startDate,
    required this.endDate,
    this.createdAt,
    this.updatedAt,
  });

  Period copyWith({
    int? id,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Period(
      id: id ?? this.id,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

extension PeriodDateUtils on Period {
  /// 经期共几天（包含起止日期）。
  int get dayCount {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return end.difference(start).inDays + 1;
  }

  /// 指定日期是否被该经期包含（包含起止日期）。
  bool containsDay(DateTime day) {
    final target = DateTime(day.year, day.month, day.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return !target.isBefore(start) && !target.isAfter(end);
  }
}
