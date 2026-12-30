import 'package:flutter/material.dart';

import '../../models/period.dart';
import '../../services/storage_service.dart';
import '../../utils/constants.dart';
import '../../utils/period_predictor.dart';

DateTime _periodDateOnly(DateTime date) =>
    DateTime(date.year, date.month, date.day);

String _periodFormatDate(DateTime date) =>
    '${date.year}年${date.month}月${date.day}日';

/// 经期管理页：查看历史经期、预测下一次经期，并支持记录的增删改。
class PeriodManagePage extends StatefulWidget {
  final DateTime? initialDate;

  const PeriodManagePage({super.key, this.initialDate});

  @override
  State<PeriodManagePage> createState() => _PeriodManagePageState();
}

class _PeriodManagePageState extends State<PeriodManagePage> {
  List<Period> _periods = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPeriods();
  }

  Future<void> _loadPeriods() async {
    try {
      final loaded = await IsarStorageService.getAllPeriods();
      if (!mounted) return;
      setState(() => _periods = loaded);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载经期记录失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _addPeriod() async {
    final saved = await showPeriodEditor(
      context,
      initialDate: widget.initialDate ?? DateTime.now(),
    );
    if (saved && mounted) {
      await _loadPeriods();
    }
  }

  Future<void> _editPeriod(Period period) async {
    final saved = await showPeriodEditor(context, period: period);
    if (saved && mounted) {
      await _loadPeriods();
    }
  }

  Future<void> _deletePeriod(Period period) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除经期记录'),
        content: Text(
          '确定要删除 ${_periodFormatDate(period.startDate)} - '
          '${_periodFormatDate(period.endDate)} 的经期记录吗？\n删除后会重新预测下一次经期。',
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
      await _loadPeriods();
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
    final prediction = predictNextPeriod(_periods);
    final periods = List<Period>.from(_periods)
      ..sort((a, b) => b.startDate.compareTo(a.startDate));

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          '经期管理',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPeriod,
        backgroundColor: AppColors.period,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('记录经期'),
        tooltip: '记录经期',
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                children: [
                  _buildPredictionCard(prediction),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      '历史经期（${periods.length}）',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF212121),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (periods.isEmpty)
                    _buildEmptyPeriods()
                  else
                    ...periods.map(_buildPeriodTile),
                ],
              ),
      ),
    );
  }

  Widget _buildPredictionCard(PeriodPrediction? prediction) {
    if (prediction == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(Icons.favorite_border, color: AppColors.period, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '还没有经期记录',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '点击右下角“记录经期”，设置起止日期后会自动预测下一次经期。',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final now = _periodDateOnly(DateTime.now());
    final daysUntil = prediction.startDate.difference(now).inDays;
    final countdown = daysUntil > 0
        ? '还有 $daysUntil 天'
        : daysUntil == 0
            ? '预计就是今天'
            : '已过 ${-daysUntil} 天';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.periodBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.periodBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, size: 18, color: AppColors.period),
              const SizedBox(width: 6),
              const Text(
                '预测经期',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.period,
                ),
              ),
              const Spacer(),
              Text(
                countdown,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.period,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${_periodFormatDate(prediction.startDate)} - ${_periodFormatDate(prediction.endDate)}',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: Color(0xFF212121),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '根据 ${prediction.basedOnPeriodCount} 次经期记录估算：'
            '平均周期 ${prediction.cycleLength} 天，预计经期 ${prediction.periodLength} 天'
            '（按最近 ${prediction.periodLengthSampleCount} 次经期记录）'
            '${prediction.usedDefaultCycle ? '（周期按默认 28 天估算）' : ''}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyPeriods() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(Icons.favorite_border, size: 42, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          Text(
            '还没有经期记录',
            style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 4),
          Text(
            '点击右下角“记录经期”添加起止日期',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodTile(Period period) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.periodBackground,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.favorite, color: AppColors.period, size: 20),
        ),
        title: Text(
          '${_periodFormatDate(period.startDate)} - ${_periodFormatDate(period.endDate)}',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF212121),
          ),
        ),
        subtitle: Text(
          '共 ${period.dayCount} 天',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        onTap: () => _editPeriod(period),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: '编辑经期',
              icon: const Icon(Icons.edit_outlined, size: 20),
              color: Colors.grey.shade600,
              visualDensity: VisualDensity.compact,
              onPressed: () => _editPeriod(period),
            ),
            IconButton(
              tooltip: '删除经期',
              icon: const Icon(Icons.delete_outline, size: 20),
              color: Colors.redAccent,
              visualDensity: VisualDensity.compact,
              onPressed: () => _deletePeriod(period),
            ),
          ],
        ),
      ),
    );
  }
}

/// 打开经期记录编辑弹窗，保存成功后返回 true。
Future<bool> showPeriodEditor(
  BuildContext context, {
  Period? period,
  DateTime? initialDate,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _PeriodEditorDialog(period: period, initialDate: initialDate),
  );
  return result == true;
}

class _PeriodEditorDialog extends StatefulWidget {
  final Period? period;
  final DateTime? initialDate;

  const _PeriodEditorDialog({this.period, this.initialDate});

  @override
  State<_PeriodEditorDialog> createState() => _PeriodEditorDialogState();
}

class _PeriodEditorDialogState extends State<_PeriodEditorDialog> {
  late DateTime _startDate;
  late DateTime _endDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final period = widget.period;
    if (period != null) {
      _startDate = _periodDateOnly(period.startDate);
      _endDate = _periodDateOnly(period.endDate);
    } else {
      final base = _periodDateOnly(widget.initialDate ?? DateTime.now());
      _startDate = base;
      _endDate = DateTime(base.year, base.month, base.day + 4);
    }
  }

  int get _dayCount => _endDate.difference(_startDate).inDays + 1;

  Future<void> _pickDate({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: isStart ? DateTime(2000) : _startDate,
      lastDate: DateTime(2100),
      helpText: isStart ? '选择经期开始日期' : '选择经期结束日期',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        final oldLength = _endDate.difference(_startDate).inDays;
        _startDate = _periodDateOnly(picked);
        if (_endDate.isBefore(_startDate)) {
          _endDate = DateTime(
            _startDate.year,
            _startDate.month,
            _startDate.day + (oldLength > 0 ? oldLength : 0),
          );
        }
      } else {
        _endDate = _periodDateOnly(picked);
      }
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final start = _periodDateOnly(_startDate);
    final end = _periodDateOnly(_endDate);
    if (end.isBefore(start)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('结束日期不能早于开始日期')),
      );
      return;
    }

    setState(() => _isSaving = true);
    final existing = widget.period;
    final period = Period(
      id: existing?.id ?? 0,
      startDate: start,
      endDate: end,
      createdAt: existing?.createdAt,
      updatedAt: existing?.updatedAt,
    );
    try {
      await IsarStorageService.savePeriod(period);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    }
  }

  Widget _buildDateRow({
    required String label,
    required DateTime value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined,
                size: 18, color: AppColors.period),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
              ),
            ),
            Text(
              _periodFormatDate(value),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF212121),
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.chevron_right, size: 18, color: Colors.grey.shade500),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.period != null;
    return AlertDialog(
      title: Text(isEditing ? '编辑经期' : '记录经期'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildDateRow(
            label: '开始日期',
            value: _startDate,
            onTap: () => _pickDate(isStart: true),
          ),
          const SizedBox(height: 12),
          _buildDateRow(
            label: '结束日期',
            value: _endDate,
            onTap: () => _pickDate(isStart: false),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.periodBackground,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.favorite, size: 16, color: AppColors.period),
                const SizedBox(width: 6),
                Text(
                  '共 $_dayCount 天',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.period,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.period,
                  ),
                )
              : const Text(
                  '保存',
                  style: TextStyle(
                    color: AppColors.period,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ],
    );
  }
}
