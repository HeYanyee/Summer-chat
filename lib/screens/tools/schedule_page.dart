import 'package:flutter/material.dart';
import 'package:summer/utils/constants.dart';

import '../../models/period.dart';
import '../../models/schedule.dart';
import '../../services/storage_service.dart';
import '../../utils/period_predictor.dart';
import 'period_manage_page.dart';
import 'schedule_edit_page.dart';

/// 日程页：月历视图 + 选中日期的日程列表。
class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  static const List<String> _weekdayNames = [
    '星期一',
    '星期二',
    '星期三',
    '星期四',
    '星期五',
    '星期六',
    '星期日',
  ];

  static const List<String> _weekdayShort = ['一', '二', '三', '四', '五', '六', '日'];

  late DateTime _focusedMonth;
  late DateTime _selectedDate;
  List<Schedule> _schedules = [];
  List<Period> _periods = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
    _loadSchedules();
  }

  Future<void> _loadSchedules() async {
    try {
      final loaded = await IsarStorageService.getAllSchedules();
      final loadedPeriods = await IsarStorageService.getAllPeriods();
      if (!mounted) return;
      setState(() {
        _schedules = loaded;
        _periods = loadedPeriods;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载日程失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static int _daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');

  static String _formatTime(DateTime time) =>
      '${_twoDigits(time.hour)}:${_twoDigits(time.minute)}';

  static String _formatDate(DateTime date) =>
      '${date.year}年${date.month}月${date.day}日';

  String _formatRange(Schedule schedule) {
    final start = schedule.startTime;
    final end = schedule.endTime;
    if (_sameDay(start, end)) {
      return '${_formatTime(start)} - ${_formatTime(end)}';
    }
    return '${_formatDate(start)} ${_formatTime(start)} - '
        '${_formatDate(end)} ${_formatTime(end)}';
  }

  void _jumpToMonth(DateTime month) {
    final target = DateTime(month.year, month.month, 1);
    final maxDay = _daysInMonth(target.year, target.month);
    final targetDay = _selectedDate.day > maxDay ? maxDay : _selectedDate.day;
    setState(() {
      _focusedMonth = target;
      _selectedDate = DateTime(target.year, target.month, targetDay);
    });
  }

  void _changeMonth(int delta) {
    _jumpToMonth(DateTime(_focusedMonth.year, _focusedMonth.month + delta, 1));
  }

  void _changeYear(int delta) {
    _jumpToMonth(
      DateTime(_focusedMonth.year + delta, _focusedMonth.month, 1),
    );
  }

  void _goToToday() {
    final now = DateTime.now();
    setState(() {
      _focusedMonth = DateTime(now.year, now.month, 1);
      _selectedDate = DateTime(now.year, now.month, now.day);
    });
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = _dateOnly(date);
      if (date.year != _focusedMonth.year ||
          date.month != _focusedMonth.month) {
        _focusedMonth = DateTime(date.year, date.month, 1);
      }
    });
  }

  Future<void> _pickYearMonth() async {
    var pickedYear = _focusedMonth.year;
    var pickedMonth = _focusedMonth.month;
    final currentYear = DateTime.now().year;
    final startYear = _focusedMonth.year < currentYear - 50
        ? _focusedMonth.year
        : currentYear - 50;
    final endYear = _focusedMonth.year > currentYear + 50
        ? _focusedMonth.year
        : currentYear + 50;
    final years = [for (var year = startYear; year <= endYear; year++) year];

    final picked = await showDialog<DateTime>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('选择年份和月份'),
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<int>(
                value: pickedYear,
                items: years
                    .map((year) => DropdownMenuItem(
                          value: year,
                          child: Text('$year年'),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => pickedYear = value);
                  }
                },
              ),
              const SizedBox(width: 12),
              DropdownButton<int>(
                value: pickedMonth,
                items: [
                  for (var month = 1; month <= 12; month++)
                    DropdownMenuItem(
                      value: month,
                      child: Text('$month月'),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => pickedMonth = value);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                DateTime(pickedYear, pickedMonth, 1),
              ),
              child: const Text('确定'),
            ),
          ],
        ),
      ),
    );

    if (picked != null && mounted) {
      _jumpToMonth(picked);
    }
  }

  Future<void> _openEditor({Schedule? schedule}) async {
    final result = await Navigator.of(context).push<Schedule>(
      MaterialPageRoute(
        builder: (_) => ScheduleEditPage(
          schedule: schedule,
          initialDate: _selectedDate,
        ),
      ),
    );
    if (result == null || !mounted) return;

    await _loadSchedules();
    if (!mounted) return;
    setState(() {
      _selectedDate = _dateOnly(result.startTime);
      _focusedMonth = DateTime(result.startTime.year, result.startTime.month, 1);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(schedule == null ? '日程已创建' : '日程已更新')),
    );
  }

  Future<void> _deleteSchedule(Schedule schedule) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除日程'),
        content: Text('确定要删除日程“${schedule.title}”吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await IsarStorageService.deleteSchedule(schedule.id);
      await _loadSchedules();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('日程已删除')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('删除失败: $e')),
        );
      }
    }
  }

  Future<void> _openPeriodManager() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PeriodManagePage(initialDate: _selectedDate),
      ),
    );
    if (!mounted) return;
    await _loadSchedules();
  }

  Future<void> _editPeriod(Period period) async {
    final saved = await showPeriodEditor(context, period: period);
    if (saved && mounted) {
      await _loadSchedules();
    }
  }

  Future<void> _deletePeriod(Period period) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除经期记录'),
        content: Text(
          '确定要删除 ${_formatDate(period.startDate)} - '
          '${_formatDate(period.endDate)} 的经期记录吗？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await IsarStorageService.deletePeriod(period.id);
      await _loadSchedules();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('经期记录已删除')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('删除失败: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final daySchedules = _schedules
        .where((schedule) => schedule.occursOnDay(_selectedDate))
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    final dayPeriods = _periods
        .where((period) => period.containsDay(_selectedDate))
        .toList()
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    final prediction = predictNextPeriod(_periods);
    final predictedOnDay =
        prediction != null && prediction.containsDay(_selectedDate);
    final totalCount =
        daySchedules.length + dayPeriods.length + (predictedOnDay ? 1 : 0);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          '日程',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: _openPeriodManager,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.favorite_border, size: 18),
            label: const Text(
              '经期',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        tooltip: '添加日程',
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 96),
                children: [
                  _buildCalendarCard(prediction),
                  const SizedBox(height: 4),
                  _buildSelectedDateHeader(totalCount),
                  if (totalCount == 0)
                    _buildEmptyDay()
                  else
                    ...[
                      ...dayPeriods.map(_buildPeriodCard),
                      if (predictedOnDay)
                        _buildPredictedPeriodCard(prediction),
                      ...daySchedules.map(_buildScheduleCard),
                    ],
                ],
              ),
      ),
    );
  }

  Widget _buildCalendarCard(PeriodPrediction? prediction) {
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final leadingDays = firstDay.weekday - 1; // 周一作为一周的第一天
    final daysInMonth = _daysInMonth(firstDay.year, firstDay.month);
    final rowCount = (leadingDays + daysInMonth + 6) ~/ 7;
    final today = _dateOnly(DateTime.now());

    return Container(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _buildCalendarHeader(),
          const Divider(height: 1, color: Color(0xFFEEEEEE)),
          const SizedBox(height: 8),
          Row(
            children: _weekdayShort
                .map(
                  (weekday) => Expanded(
                    child: Center(
                      child: Text(
                        weekday,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 4),
          for (var row = 0; row < rowCount; row++)
            Row(
              children: [
                for (var column = 0; column < 7; column++)
                  Expanded(
                    child: _buildDayCell(
                      DateTime(
                        firstDay.year,
                        firstDay.month,
                        1 - leadingDays + row * 7 + column,
                      ),
                      today,
                      prediction,
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 6),
          _buildLegend(),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildLegendItem(AppColors.primary, '日程'),
        const SizedBox(width: 16),
        _buildLegendItem(AppColors.period, '经期'),
        const SizedBox(width: 16),
        _buildLegendItem(AppColors.periodPredicted, '预测经期'),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildDot(color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _buildDot(Color color) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }

  Widget _buildCalendarHeader() {
    final primary = Theme.of(context).primaryColor;
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: '上一年',
              icon: const Icon(Icons.keyboard_double_arrow_left),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              onPressed: () => _changeYear(-1),
            ),
            IconButton(
              tooltip: '上一月',
              icon: const Icon(Icons.chevron_left),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              onPressed: () => _changeMonth(-1),
            ),
            Expanded(
              child: TextButton(
                onPressed: _pickYearMonth,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.black87,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${_focusedMonth.year}年${_focusedMonth.month}月',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, size: 22),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: '下一月',
              icon: const Icon(Icons.chevron_right),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              onPressed: () => _changeMonth(1),
            ),
            IconButton(
              tooltip: '下一年',
              icon: const Icon(Icons.keyboard_double_arrow_right),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              onPressed: () => _changeYear(1),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: _goToToday,
              icon: Icon(Icons.today, size: 16, color: primary),
              label: Text(
                '回到今天',
                style: TextStyle(fontSize: 13, color: primary),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDayCell(
    DateTime date,
    DateTime today,
    PeriodPrediction? prediction,
  ) {
    final primary = Theme.of(context).primaryColor;
    final inMonth = date.year == _focusedMonth.year &&
        date.month == _focusedMonth.month;
    final isSelected = _sameDay(date, _selectedDate);
    final isToday = _sameDay(date, today);
    final hasSchedule = _schedules.any((s) => s.occursOnDay(date));
    final hasPeriod = _periods.any((p) => p.containsDay(date));
    final isPredicted = prediction != null && prediction.containsDay(date);
    final labels = <String>[
      if (hasSchedule) '有日程',
      if (hasPeriod) '经期',
      if (isPredicted) '预测经期',
    ];

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${date.year}年${date.month}月${date.day}日'
          '${labels.isEmpty ? '' : '，${labels.join('，')}'}',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _selectDate(date),
        child: SizedBox(
          height: 50,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? primary : Colors.transparent,
                  shape: BoxShape.circle,
                  border: isToday && !isSelected
                      ? Border.all(color: primary, width: 1.5)
                      : null,
                ),
                child: Text(
                  '${date.day}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight:
                        isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                    color: isSelected
                        ? Colors.white
                        : inMonth
                            ? const Color(0xFF212121)
                            : Colors.grey.shade400,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 6,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (hasSchedule) _buildDot(AppColors.primary),
                    if (hasSchedule && (hasPeriod || isPredicted))
                      const SizedBox(width: 2),
                    if (hasPeriod) _buildDot(AppColors.period),
                    if (hasPeriod && isPredicted) const SizedBox(width: 2),
                    if (isPredicted) _buildDot(AppColors.periodPredicted),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedDateHeader(int count) {
    final weekday = _weekdayNames[_selectedDate.weekday - 1];
    final isToday = _sameDay(_selectedDate, DateTime.now());
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(_selectedDate),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF212121),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$weekday${isToday ? ' · 今天' : ''}${count > 0 ? ' · $count 项日程' : ''}',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('添加'),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyDay() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(Icons.event_available_outlined, size: 44, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          Text(
            '这一天还没有日程',
            style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 4),
          Text(
            '点击“添加”或右下角按钮创建日程',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodCard(Period period) {
    final dayNumber =
        _dateOnly(_selectedDate).difference(_dateOnly(period.startDate)).inDays +
            1;
    return Card(
      margin: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      elevation: 0,
      color: AppColors.periodBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.periodBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _editPeriod(period),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                height: 44,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  color: AppColors.period,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.favorite,
                          size: 16,
                          color: AppColors.period,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          '经期',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF212121),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.periodBorder),
                          ),
                          child: Text(
                            '第 $dayNumber 天',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.period,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_formatDate(period.startDate)} - '
                      '${_formatDate(period.endDate)} · 共 ${period.dayCount} 天',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: '编辑经期',
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    color: Colors.grey.shade600,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => _editPeriod(period),
                  ),
                  IconButton(
                    tooltip: '删除经期',
                    icon: const Icon(Icons.delete_outline, size: 20),
                    color: Colors.redAccent,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => _deletePeriod(period),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPredictedPeriodCard(PeriodPrediction prediction) {
    return Container(
      margin: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      decoration: BoxDecoration(
        color: AppColors.periodBackground.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.periodPredicted),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _openPeriodManager,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                height: 44,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  color: AppColors.periodPredicted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          size: 16,
                          color: AppColors.period,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          '预测经期',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.period,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_formatDate(prediction.startDate)} - '
                      '${_formatDate(prediction.endDate)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF212121),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '根据 ${prediction.basedOnPeriodCount} 次经期记录预测：'
                      '平均周期 ${prediction.cycleLength} 天，'
                      '预计经期 ${prediction.periodLength} 天'
                      '（按最近 ${prediction.periodLengthSampleCount} 次经期记录）'
                      '${prediction.usedDefaultCycle ? '（周期按默认 28 天估算）' : ''}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: Colors.grey.shade500),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScheduleCard(Schedule schedule) {
    return Card(
      margin: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openEditor(schedule: schedule),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                height: 44,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      schedule.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF212121),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 14, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _formatRange(schedule),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (schedule.content.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        schedule.content,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: '编辑日程',
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    color: Colors.grey.shade600,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => _openEditor(schedule: schedule),
                  ),
                  IconButton(
                    tooltip: '删除日程',
                    icon: const Icon(Icons.delete_outline, size: 20),
                    color: Colors.redAccent,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => _deleteSchedule(schedule),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
