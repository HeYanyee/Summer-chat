import 'package:flutter/material.dart';

import '../../models/schedule.dart';
import '../../services/storage_service.dart';

/// 新建 / 编辑日程页面。
class ScheduleEditPage extends StatefulWidget {
  final Schedule? schedule;
  final DateTime? initialDate;

  const ScheduleEditPage({super.key, this.schedule, this.initialDate});

  @override
  State<ScheduleEditPage> createState() => _ScheduleEditPageState();
}

class _ScheduleEditPageState extends State<ScheduleEditPage> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late DateTime _startTime;
  late DateTime _endTime;
  bool _isSaving = false;

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');

  static String _formatTime(DateTime time) =>
      '${_twoDigits(time.hour)}:${_twoDigits(time.minute)}';

  static String _formatDate(DateTime date) =>
      '${date.year}年${date.month}月${date.day}日';

  @override
  void initState() {
    super.initState();
    final schedule = widget.schedule;
    _titleController = TextEditingController(text: schedule?.title ?? '');
    _contentController = TextEditingController(text: schedule?.content ?? '');

    if (schedule != null) {
      _startTime = schedule.startTime;
      _endTime = schedule.endTime;
    } else {
      final base = widget.initialDate ?? DateTime.now();
      _startTime = DateTime(base.year, base.month, base.day, 9, 0);
      _endTime = DateTime(base.year, base.month, base.day, 10, 0);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _setStartTime(DateTime newStart) {
    final oldDuration = _endTime.difference(_startTime);
    final duration =
        oldDuration > Duration.zero ? oldDuration : const Duration(hours: 1);
    setState(() {
      _startTime = newStart;
      if (!_endTime.isAfter(_startTime)) {
        _endTime = _startTime.add(duration);
      }
    });
  }

  Future<void> _pickDate({required bool isStart}) async {
    final current = isStart ? _startTime : _endTime;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: isStart ? '选择开始日期' : '选择结束日期',
    );
    if (picked == null || !mounted) return;
    final updated =
        DateTime(picked.year, picked.month, picked.day, current.hour, current.minute);
    if (isStart) {
      _setStartTime(updated);
    } else {
      setState(() => _endTime = updated);
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _startTime : _endTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      helpText: isStart ? '选择开始时间' : '选择结束时间',
    );
    if (picked == null || !mounted) return;
    final updated =
        DateTime(current.year, current.month, current.day, picked.hour, picked.minute);
    if (isStart) {
      _setStartTime(updated);
    } else {
      setState(() => _endTime = updated);
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _showMessage('请输入日程标题');
      return;
    }
    if (!_endTime.isAfter(_startTime)) {
      _showMessage('结束时间必须晚于开始时间');
      return;
    }

    setState(() => _isSaving = true);
    final existing = widget.schedule;
    final schedule = Schedule(
      id: existing?.id ?? 0,
      title: title,
      content: _contentController.text.trim(),
      startTime: _startTime,
      endTime: _endTime,
      createdAt: existing?.createdAt,
      updatedAt: existing?.updatedAt,
    );

    try {
      await IsarStorageService.saveSchedule(schedule);
      if (!mounted) return;
      Navigator.pop(context, schedule);
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        _showMessage('保存失败: $e');
      }
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  Widget _buildDateTimePicker({
    required String label,
    required DateTime value,
    required bool isStart,
  }) {
    final primary = Theme.of(context).primaryColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF212121),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: OutlinedButton.icon(
                onPressed: () => _pickDate(isStart: isStart),
                icon: Icon(Icons.calendar_today_outlined, size: 18, color: primary),
                label: Text(
                  _formatDate(value),
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                ),
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: OutlinedButton.icon(
                onPressed: () => _pickTime(isStart: isStart),
                icon: Icon(Icons.schedule, size: 18, color: primary),
                label: Text(
                  _formatTime(value),
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                ),
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.schedule != null;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          isEditing ? '编辑日程' : '新建日程',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _titleController,
              autofocus: !isEditing,
              textInputAction: TextInputAction.next,
              decoration: _inputDecoration(
                label: '标题',
                hint: '例如：项目会议',
              ),
            ),
            const SizedBox(height: 20),
            _buildDateTimePicker(
              label: '开始时间',
              value: _startTime,
              isStart: true,
            ),
            const SizedBox(height: 16),
            _buildDateTimePicker(
              label: '结束时间',
              value: _endTime,
              isStart: false,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _contentController,
              minLines: 4,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              decoration: _inputDecoration(
                label: '内容（可选）',
                hint: '补充日程详情...',
              ),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade300,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      '保存',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
