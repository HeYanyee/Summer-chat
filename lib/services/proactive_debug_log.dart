import 'package:flutter/foundation.dart';

class ProactiveDebugLogEntry {
  final DateTime time;
  final String message;

  const ProactiveDebugLogEntry({required this.time, required this.message});

  String get formatted {
    String two(int value) => value.toString().padLeft(2, '0');
    final three = time.millisecond.toString().padLeft(3, '0');
    return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}.$three '
        '$message';
  }
}

/// 主动联系功能的轻量调试日志。
///
/// 同时输出到 debugPrint（可用 adb logcat / flutter run 查看）并保存在内存
/// 环形缓冲中，方便在「陪伴设置 → 查看主动联系调试日志」里直接查看或复制。
class ProactiveDebugLog {
  ProactiveDebugLog._();

  static final ProactiveDebugLog instance = ProactiveDebugLog._();

  static const int maxEntries = 300;
  static const int maxMessageChars = 2000;

  final List<ProactiveDebugLogEntry> _entries = [];
  final ValueNotifier<int> revision = ValueNotifier(0);

  List<ProactiveDebugLogEntry> get entries => List.unmodifiable(_entries);

  bool get isEmpty => _entries.isEmpty;

  void add(String message) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;
    final clipped = trimmed.length > maxMessageChars
        ? '${trimmed.substring(0, maxMessageChars)}…'
        : trimmed;
    final entry = ProactiveDebugLogEntry(
      time: DateTime.now(),
      message: clipped,
    );
    _entries.add(entry);
    if (_entries.length > maxEntries) {
      _entries.removeAt(0);
    }
    debugPrint('[主动联系] ${entry.formatted}');
    revision.value++;
  }

  String dump() => _entries.map((entry) => entry.formatted).join('\n');

  void clear() {
    _entries.clear();
    revision.value++;
  }
}
