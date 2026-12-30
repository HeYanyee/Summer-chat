import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../models/character_card.dart';
import '../models/chat_message.dart';
import '../models/chat_session.dart';
import 'notification_service.dart';
import 'proactive_debug_log.dart';
import 'proactive_decision_service.dart';
import 'storage_service.dart';

const String _pending = 'pending';
const String _sent = 'sent';
const String _skipped = 'skipped';
const String _failed = 'failed';

/// 主页面通过该 RouteObserver 获知是否有其他页面覆盖在陪伴页之上。
final RouteObserver<ModalRoute<dynamic>> proactiveRouteObserver =
    RouteObserver<ModalRoute<dynamic>>();

class _ProactiveSlot {
  final String id;
  final String dateKey;
  final DateTime scheduledAt;
  String status;
  int attempts;
  DateTime? nextAttemptAt;
  DateTime? processedAt;

  _ProactiveSlot({
    required this.id,
    required this.dateKey,
    required this.scheduledAt,
    this.status = _pending,
    this.attempts = 0,
    this.nextAttemptAt,
    this.processedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'dateKey': dateKey,
    'scheduledAt': scheduledAt.toIso8601String(),
    'status': status,
    'attempts': attempts,
    'nextAttemptAt': nextAttemptAt?.toIso8601String(),
    'processedAt': processedAt?.toIso8601String(),
  };

  static _ProactiveSlot? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final map = raw.cast<String, dynamic>();
    final id = map['id'];
    final dateKey = map['dateKey'];
    final at = DateTime.tryParse(map['scheduledAt']?.toString() ?? '');
    if (id is! String || dateKey is! String || at == null) return null;
    return _ProactiveSlot(
      id: id,
      dateKey: dateKey,
      scheduledAt: at,
      status: map['status']?.toString() ?? _pending,
      attempts: (map['attempts'] as num?)?.toInt() ?? 0,
      nextAttemptAt: DateTime.tryParse(map['nextAttemptAt']?.toString() ?? ''),
      processedAt: DateTime.tryParse(map['processedAt']?.toString() ?? ''),
    );
  }
}

class _ProactiveState {
  bool enabled = false;
  int timesPerDay = 2;
  int? targetCharacterId;
  List<String> plannedDates = [];
  List<_ProactiveSlot> slots = [];
  String? idleSentDateKey;
  int idleSentCount = 0;

  _ProactiveState();

  factory _ProactiveState.fromJson(Map<String, dynamic> map) {
    final state = _ProactiveState()
      ..enabled = map['enabled'] == true
      ..timesPerDay = ((map['timesPerDay'] as num?)?.toInt() ?? 2)
          .clamp(1, 5)
          .toInt()
      ..targetCharacterId = (map['targetCharacterId'] as num?)?.toInt()
      ..idleSentDateKey = map['idleSentDateKey']?.toString()
      ..idleSentCount = (map['idleSentCount'] as num?)?.toInt() ?? 0;
    final dates = map['plannedDates'];
    if (dates is List) {
      state.plannedDates = dates.whereType<String>().toList();
    }
    final slots = map['slots'];
    if (slots is List) {
      state.slots = slots
          .map(_ProactiveSlot.fromJson)
          .whereType<_ProactiveSlot>()
          .toList();
    }
    return state;
  }

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'timesPerDay': timesPerDay,
    'targetCharacterId': targetCharacterId,
    'plannedDates': plannedDates,
    'slots': slots.map((slot) => slot.toJson()).toList(),
    'idleSentDateKey': idleSentDateKey,
    'idleSentCount': idleSentCount,
  };
}

class _ProactiveTarget {
  final CharacterCard card;
  final ChatSession session;

  const _ProactiveTarget({required this.card, required this.session});
}

/// 每日随机主动联系服务。
///
/// 每天在 00:00–24:00 之间随机抽取 1~5 个时间点，到点让
/// [ProactiveDecisionService] 结合最近的共享会话、当前时间和可用工具决定
/// 是否发送消息。错过的已排期时间点会在 App 恢复/启动后按顺序补发判定。
///
/// 另外，当用户持续停留在陪伴页（App 可见、陪伴 Tab 选中、主页面路由在最上层）
/// 且未在生成回复时，每随机 5~10 分钟触发一次空闲主动联系决策；离开页面、
/// 切到其他应用、发送消息/触发回复或正在回复期间都会取消并重新计时。
class ProactiveMessageService with WidgetsBindingObserver {
  static final ProactiveMessageService _instance =
      ProactiveMessageService._internal();
  factory ProactiveMessageService() => _instance;
  ProactiveMessageService._internal();

  static const String _fileName = 'proactive_message_state.json';
  static const int _maxAttempts = 3;
  static const Duration _retryDelay = Duration(minutes: 5);
  static const Duration _historyRetention = Duration(days: 7);
  static const int idleMinMinutes = 5;
  static const int idleMaxMinutes = 10;

  Future<void>? _initFuture;
  Future<void> _persistQueue = Future<void>.value();
  String _filePath = '';
  _ProactiveState _state = _ProactiveState();
  Timer? _timer;
  Timer? _idleTimer;
  DateTime? _idleScheduledAt;
  DateTime? _idlePresenceStartedAt;
  bool _companionPageVisible = false;
  bool _companionBusy = false;
  bool _idleDue = false;
  int _idleRound = 0;
  bool _checking = false;
  bool _checkAgain = false;
  bool _appInForeground = true;
  bool _appVisible = true;
  final math.Random _random = math.Random();

  /// 状态/计划版本号，设置页或调试 UI 可监听。
  final ValueNotifier<int> revision = ValueNotifier(0);

  /// 主动消息成功写入会话时发出会话 id（供角色聊天页刷新）。
  final StreamController<int> _sentController =
      StreamController<int>.broadcast();
  final StreamController<ChatMessage> _messageCreatedController =
      StreamController<ChatMessage>.broadcast();

  Stream<int> get onMessageSent => _sentController.stream;

  /// 仅在新主动消息成功保存后发出该消息（包含 id 和正文），供陪伴页自动朗读。
  /// 补发防重跳过已有消息时不会发出此事件，避免重复朗读旧消息。
  Stream<ChatMessage> get onMessageCreated => _messageCreatedController.stream;

  bool get enabled => _state.enabled;
  int get timesPerDay => _state.timesPerDay;

  /// 下一次陪伴页空闲决策的触发时间；当前不在挂机状态时为 null。
  DateTime? get nextIdleAt => _idleScheduledAt;

  bool get _canRunIdle =>
      _initFuture != null &&
      _state.enabled &&
      _companionPageVisible &&
      _appVisible &&
      !_companionBusy;

  void _log(String message) => ProactiveDebugLog.instance.add(message);

  static String _clock(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}:'
      '${value.second.toString().padLeft(2, '0')}';

  static String _oneLine(String text, [int maxLength = 800]) {
    final compact = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compact.length <= maxLength) return compact;
    return '${compact.substring(0, maxLength)}…';
  }

  String _idleBlockReason() {
    if (_initFuture == null) return '服务尚未初始化';
    if (!_state.enabled) return '主动联系开关已关闭';
    if (!_companionPageVisible) return '当前不在陪伴页（未选中陪伴 Tab 或有其他页面覆盖）';
    if (!_appVisible) return 'App 不可见（后台/锁屏）';
    if (_companionBusy) return '陪伴页正在生成普通 AI 回复';
    return '条件未知';
  }

  /// 下一个待处理时间点（便于 UI 展示，不参与调度）。
  DateTime? get nextPendingAt {
    DateTime? next;
    for (final slot in _state.slots) {
      if (slot.status != _pending) continue;
      final at = _effectiveTime(slot);
      if (next == null || at.isBefore(next)) next = at;
    }
    return next;
  }

  Future<void> initialize() => _initFuture ??= _initialize();

  Future<void> _initialize() async {
    final dir = await getApplicationDocumentsDirectory();
    _filePath = '${dir.path}/$_fileName';
    await _loadState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _appInForeground =
        lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _appVisible =
        lifecycle == null ||
        lifecycle == AppLifecycleState.resumed ||
        lifecycle == AppLifecycleState.inactive;
    _log(
      '服务初始化：开关=${_state.enabled ? '开' : '关'}，每天随机次数=${_state.timesPerDay}，'
      '绑定角色=${_state.targetCharacterId}，App前台=$_appInForeground，'
      'App可见=$_appVisible，'
      '生命周期=${lifecycle?.name ?? 'null'}，待处理每日机会=${_state.slots.where((s) => s.status == _pending).length}，'
      '空闲计时=${_idleScheduledAt == null ? '未启动' : _clock(_idleScheduledAt!)}',
    );
    unawaited(_checkNow());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final wasVisible = _appVisible;
    _appInForeground = state == AppLifecycleState.resumed;
    // Android 多窗口/浮窗等场景下，Activity 会失去焦点但仍保持可见
    //（Flutter 对应 inactive）。只有真正不可见的 hidden/paused 才应清空
    // 挂机计时；inactive ↔ resumed 的焦点变化不能重置连续停留时长或计时。
    _appVisible =
        state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
    _log(
      'App 生命周期变化：${state.name}（App前台=$_appInForeground，'
      'App可见=$_appVisible）',
    );
    if (_appVisible) {
      if (!wasVisible) {
        // 从 hidden/paused 重新可见（可能是先到 inactive 再到 resumed）。
        _restartIdleCycle('App重新可见（${state.name}）');
        unawaited(_checkNow());
      } else {
        _log('App 仍可见（${state.name}），仅焦点变化，空闲计时继续');
        if (state == AppLifecycleState.resumed) {
          unawaited(_checkNow());
        }
      }
    } else {
      _clearIdleCycle('App不可见（${state.name}）');
    }
  }

  Future<void> _loadState() async {
    try {
      final file = File(_filePath);
      if (!await file.exists()) return;
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        _state = _ProactiveState.fromJson(decoded.cast<String, dynamic>());
        _deduplicateSlots();
      }
    } catch (e) {
      debugPrint('读取主动联系状态失败: $e');
    }
  }

  Future<void> _persist() {
    // 串行化状态写入，防止并发/快速连续保存时较旧的快照最后落盘，
    // 下次启动又把已经补发过的 pending 槽位读回来造成重复补发。
    final snapshot = jsonEncode(_state.toJson());
    final next = _persistQueue.then((_) async {
      try {
        await File(_filePath).writeAsString(snapshot, flush: true);
      } catch (e) {
        debugPrint('保存主动联系状态失败: $e');
      }
    });
    _persistQueue = next;
    return next;
  }

  /// 清理状态文件中可能重复的每日机会记录（同一 id 只保留一条）。
  /// 优先保留已处理（sent/skipped/failed）的记录，避免一条已发送、另一条
  /// 同 id 的 pending 记录在补发时再次触发。
  void _deduplicateSlots() {
    final unique = <String, _ProactiveSlot>{};
    var removed = 0;
    for (final slot in _state.slots) {
      final existing = unique[slot.id];
      if (existing == null) {
        unique[slot.id] = slot;
        continue;
      }
      removed++;
      if (existing.status == _pending && slot.status != _pending) {
        unique[slot.id] = slot;
      }
    }
    if (removed > 0) {
      _state.slots = unique.values.toList();
      _log(
        '清理重复每日机会记录 $removed 条：${_state.slots.map((s) => s.id).length} 个唯一槽位',
      );
    }
  }

  void _bumpRevision() {
    revision.value++;
  }

  static String _dateKey(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  static DateTime _effectiveTime(_ProactiveSlot slot) {
    final retry = slot.nextAttemptAt;
    if (retry != null && retry.isAfter(slot.scheduledAt)) return retry;
    return slot.scheduledAt;
  }

  static const int _scheduledMessageIdBase = 4000000000000000000;

  /// 每日随机补发使用确定性消息 ID：同一会话、同一天、同一分钟槽位无论被
  /// 重复处理多少次，都只会覆盖同一条 ChatMessage，不会出现双份消息。
  int _scheduledMessageIdFor(_ProactiveSlot slot, int sessionId) {
    final dateNumber = int.tryParse(slot.dateKey.replaceAll('-', ''));
    if (dateNumber == null) return DateTime.now().microsecondsSinceEpoch;
    final minute = slot.scheduledAt.hour * 60 + slot.scheduledAt.minute;
    final sessionPart = sessionId.abs() % 10000000;
    return _scheduledMessageIdBase +
        (dateNumber * 1440 + minute) * 10000000 +
        sessionPart;
  }

  Future<bool> _scheduledMessageAlreadyExists(int messageId) async {
    try {
      final isar = await IsarStorageService.database;
      final existing = isar.chatMessages.get(messageId);
      if (existing == null) return false;
      _log(
        '补发防重：消息ID=$messageId 已存在'
        '（session=${existing.sessionId}，role=${existing.role}），视为已补发',
      );
      return true;
    } catch (e) {
      _log('补发防重检查失败（继续正常决策）：$e');
      return false;
    }
  }

  List<_ProactiveSlot> _generateSlotsForDay(
    DateTime now, {
    required int startMinute,
    int? countOverride,
  }) {
    final available = 1440 - startMinute;
    final wanted = (countOverride ?? _state.timesPerDay).clamp(1, 5).toInt();
    if (available <= 0 || wanted <= 0) return [];
    final pool = List<int>.generate(available, (i) => startMinute + i)
      ..shuffle(_random);
    final selected = pool.take(math.min(wanted, available)).toList()..sort();
    final dayStart = DateTime(now.year, now.month, now.day);
    final dateKey = _dateKey(dayStart);
    return selected
        .map(
          (minute) => _ProactiveSlot(
            id: 'proactive_${dateKey}_$minute',
            dateKey: dateKey,
            scheduledAt: dayStart.add(Duration(minutes: minute)),
          ),
        )
        .toList(growable: false);
  }

  Future<void> _ensurePlanForDay(DateTime now, {required bool fromNow}) async {
    final dateKey = _dateKey(now);
    if (_state.plannedDates.contains(dateKey)) return;
    if (_state.slots.any((slot) => slot.dateKey == dateKey)) {
      // 状态中已有当天记录但 plannedDates 丢失时只修复标记，不再重新随机，
      // 否则会给同一天追加一批重复的补发机会。
      _state.plannedDates.add(dateKey);
      _log('修复每日随机计划日期标记：$dateKey 已有记录，不重复生成');
      await _persist();
      _bumpRevision();
      return;
    }
    final startMinute = fromNow ? now.hour * 60 + now.minute + 1 : 0;
    _state.slots.addAll(_generateSlotsForDay(now, startMinute: startMinute));
    _state.plannedDates.add(dateKey);
    await _persist();
    _bumpRevision();
  }

  Future<bool> setEnabled(bool value) async {
    await initialize();
    _log('主动联系开关请求：${value ? '开启' : '关闭'}（当前=${_state.enabled ? '开' : '关'}）');
    if (_state.enabled == value) return true;
    if (!value) {
      _state
        ..enabled = false
        ..slots = []
        ..plannedDates = []
        ..targetCharacterId = null;
      _timer?.cancel();
      _timer = null;
      _clearIdleCycle('主动联系开关被关闭');
      await _persist();
      _bumpRevision();
      _log('主动联系已关闭：每日随机计划与空闲计时已清空');
      return true;
    }

    final target = await _resolveTarget();
    if (target == null) {
      _log('主动联系开启失败：未绑定陪伴角色');
      return false;
    }
    final now = DateTime.now();
    _state
      ..enabled = true
      ..targetCharacterId = target.card.id
      ..slots = []
      ..plannedDates = [];
    await _ensurePlanForDay(now, fromNow: true);
    await _persist();
    _bumpRevision();
    _scheduleNextTimer();
    _restartIdleCycle('主动联系开启');
    unawaited(_checkNow());
    _log('主动联系已开启：角色=${target.card.name}，每日随机 ${_state.timesPerDay} 次');
    return true;
  }

  Future<void> setTimesPerDay(int value) async {
    await initialize();
    final next = value.clamp(1, 5).toInt();
    if (next == _state.timesPerDay) return;
    _state.timesPerDay = next;
    if (_state.enabled) {
      final now = DateTime.now();
      final todayKey = _dateKey(now);
      final processedToday = _state.slots
          .where((slot) => slot.dateKey == todayKey && slot.status != _pending)
          .length;
      final remaining = math.max(0, next - processedToday);
      // 次数调整后立即重新安排今天尚未处理的机会，已发/已跳过的历史保留；
      // 之前已错过但仍 pending 的今天时间点按新的次数重新抽样。
      _state.slots.removeWhere(
        (slot) => slot.dateKey == todayKey && slot.status == _pending,
      );
      _state.plannedDates.remove(todayKey);
      if (remaining > 0) {
        final startMinute = now.hour * 60 + now.minute + 1;
        _state.slots.addAll(
          _generateSlotsForDay(
            now,
            startMinute: startMinute,
            countOverride: remaining,
          ),
        );
      }
      _state.plannedDates.add(todayKey);
    }
    await _persist();
    _bumpRevision();
    if (_state.enabled) {
      _scheduleNextTimer();
      unawaited(_checkNow());
    }
  }

  /// 陪伴绑定角色变化后调用：立即检查/重置计划。
  Future<void> onCompanionBindingChanged() async {
    await initialize();
    _log('陪伴绑定角色发生变化，重新检查主动联系目标');
    // 可能触发补发决策（网络请求），不阻塞设置页的绑定/解绑反馈。
    unawaited(_checkNow());
  }

  /// 陪伴 Tab 选中状态 + 主页面路由是否在最上层；由 MainScreen 更新。
  Future<void> setCompanionPageVisible(bool visible) async {
    await initialize();
    if (_companionPageVisible == visible) return;
    _companionPageVisible = visible;
    _log('陪伴页可见状态=${visible ? '可见' : '不可见'}');
    _onIdlePresenceChanged('陪伴页可见=${visible ? '是' : '否'}');
  }

  /// 陪伴页正在生成普通回复（发送消息 / Live2D 动作）时暂停并重置空闲计时，
  /// 防止空闲主动消息与正常回复并发或紧接着打断对话。
  void setCompanionBusy(bool busy) {
    if (_companionBusy == busy) return;
    _companionBusy = busy;
    _log('陪伴页普通回复忙碌状态=${busy ? '忙碌' : '空闲'}');
    _onIdlePresenceChanged('陪伴页忙碌=${busy ? '是' : '否'}');
  }

  void _onIdlePresenceChanged([String reason = '']) {
    if (_canRunIdle) {
      _restartIdleCycle(reason);
    } else {
      _clearIdleCycle(reason);
    }
  }

  void _cancelIdleTimerOnly() {
    _idleTimer?.cancel();
    _idleTimer = null;
    _idleScheduledAt = null;
  }

  void _clearIdleCycle([String reason = '']) {
    final scheduled = _idleScheduledAt;
    final hadTimer = _idleTimer != null;
    final hadDue = _idleDue;
    final hadPresence = _idlePresenceStartedAt != null;
    _cancelIdleTimerOnly();
    _idleDue = false;
    _idlePresenceStartedAt = null;
    _idleRound = 0;
    if (hadTimer || hadDue || hadPresence) {
      final detail = scheduled != null
          ? '原定 ${_clock(scheduled)} 触发'
          : (hadDue ? '空闲机会已到点、正在等待检查' : '');
      _log(
        '空闲计时结束/取消${reason.isEmpty ? '' : '：$reason'}'
        '${detail.isEmpty ? '' : '（$detail）'}',
      );
    }
  }

  void _restartIdleCycle([String reason = '']) {
    _clearIdleCycle();
    if (!_canRunIdle) {
      _log('空闲计时未启动${reason.isEmpty ? '' : '（$reason）'}：${_idleBlockReason()}');
      return;
    }
    _idlePresenceStartedAt = DateTime.now();
    _log(
      '空闲连续停留开始计时${reason.isEmpty ? '' : '（$reason）'}：'
      '${_clock(_idlePresenceStartedAt!)} 起算',
    );
    _scheduleIdleTimer();
  }

  void _scheduleIdleTimer() {
    _cancelIdleTimerOnly();
    _idleDue = false;
    if (!_canRunIdle) {
      _log('空闲计时未安排：${_idleBlockReason()}');
      return;
    }
    final minutes =
        idleMinMinutes + _random.nextInt(idleMaxMinutes - idleMinMinutes + 1);
    final delay = Duration(minutes: minutes);
    final startedAt = DateTime.now();
    final fireAt = startedAt.add(delay);
    _idleScheduledAt = fireAt;
    _log(
      '空闲计时开始：${_clock(startedAt)} 起计时，随机等待 $minutes 分钟，'
      '计划 ${_clock(fireAt)}（${fireAt.toIso8601String()}）触发',
    );
    _idleTimer = Timer(delay, () {
      final firedAt = DateTime.now();
      _log(
        '空闲计时到点：${_clock(firedAt)}（计划 ${_clock(fireAt)}），'
        '前台=$_appInForeground，App可见=$_appVisible，陪伴页可见=$_companionPageVisible，'
        '忙碌=$_companionBusy，开关=${_state.enabled ? '开' : '关'}',
      );
      _idleTimer = null;
      _idleScheduledAt = null;
      if (!_canRunIdle) {
        _log('空闲机会跳过：${_idleBlockReason()}');
        return;
      }
      _idleDue = true;
      _log('空闲机会开始检查（第 ${_idleRound + 1} 次挂机机会）');
      unawaited(_checkNow());
    });
  }

  /// 仅测试使用：跳过 5~10 分钟等待，立即模拟一次空闲机会到期。
  Future<void> debugTriggerIdleDecisionNow() async {
    await initialize();
    if (!_canRunIdle) {
      _log('调试立即触发空闲决策失败：${_idleBlockReason()}');
      return;
    }
    _log('调试立即触发空闲决策');
    _idleDue = true;
    await _checkNow();
  }

  Future<_ProactiveTarget?> _resolveTarget() async {
    final id = await ToolStorageService().loadCompanionCharacterId();
    if (id == null || id == 0) return null;
    final card = await IsarStorageService.getCharacterCardById(id);
    if (card == null || card.session == 0) return null;
    final session = await IsarStorageService.getSession(card.session);
    if (session == null) return null;
    session.characterCard = card;
    return _ProactiveTarget(card: card, session: session);
  }

  Future<void> _checkNow() async {
    if (_initFuture == null) return;
    if (_checking) {
      _checkAgain = true;
      return;
    }
    _checking = true;
    try {
      await _performCheck();
    } catch (e, stack) {
      _log(
        '主动联系检查失败：$e\n'
        '${stack.toString().split('\n').take(8).join('\n')}',
      );
      debugPrint('主动联系检查失败: $e');
    } finally {
      _checking = false;
      if (_checkAgain) {
        _checkAgain = false;
        unawaited(_checkNow());
      }
    }
  }

  Future<void> _performCheck() async {
    if (!_state.enabled) {
      _timer?.cancel();
      _timer = null;
      _clearIdleCycle('主动联系开关已关闭');
      return;
    }

    _deduplicateSlots();

    final target = await _resolveTarget();
    if (target == null) {
      // 解绑后停用，避免继续向旧会话发消息。
      _state
        ..enabled = false
        ..targetCharacterId = null
        ..plannedDates = []
        ..slots = [];
      _timer?.cancel();
      _timer = null;
      _clearIdleCycle('未找到陪伴绑定目标');
      await _persist();
      _bumpRevision();
      return;
    }

    final targetChanged = _state.targetCharacterId != target.card.id;
    if (targetChanged) {
      _state
        ..targetCharacterId = target.card.id
        ..plannedDates = []
        ..slots = []
        ..idleSentDateKey = null
        ..idleSentCount = 0;
      await _persist();
      _bumpRevision();
      _restartIdleCycle('切换绑定角色');
    }

    final now = DateTime.now();
    // 切换绑定角色时从当前时刻开始排期，不把新角色今天早已过去的时间点
    // 当作它错过的机会；同一角色跨重启则保留全天计划并补发错过的点。
    await _ensurePlanForDay(now, fromNow: targetChanged);

    var processedAny = false;
    while (_state.enabled) {
      final current = DateTime.now();
      final due =
          _state.slots
              .where(
                (slot) =>
                    slot.status == _pending &&
                    !_effectiveTime(slot).isAfter(current),
              )
              .toList()
            ..sort((a, b) => _effectiveTime(a).compareTo(_effectiveTime(b)));
      if (due.isEmpty) break;
      await _processSlot(due.first, target);
      await _persist();
      _bumpRevision();
      processedAny = true;
    }

    final hadIdleDue = _idleDue;
    if (hadIdleDue) {
      _idleDue = false;
      // 已经处理了到期的每日随机机会时跳过这次空闲触发，避免短时间连续
      // 两次主动联系；空闲计时仍会从当前时刻重新随机。
      if (_canRunIdle && !processedAny) {
        await _processIdleDecision(target);
        await _persist();
        _bumpRevision();
        processedAny = true;
      } else if (processedAny) {
        _log('空闲机会到期，但刚处理了每日随机机会，跳过本次空闲决策并重排计时');
      } else {
        _log('空闲机会到期但条件不再满足（${_idleBlockReason()}），跳过并重排计时');
      }
    }

    await _pruneHistory();
    _scheduleNextTimer();
    if (processedAny || hadIdleDue) {
      if (_canRunIdle) {
        _scheduleIdleTimer();
      } else {
        _cancelIdleTimerOnly();
      }
    }
  }

  Future<void> _processSlot(
    _ProactiveSlot slot,
    _ProactiveTarget target,
  ) async {
    final now = DateTime.now();
    final dateSlots =
        _state.slots.where((item) => item.dateKey == slot.dateKey).toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final opportunityIndex =
        dateSlots.indexWhere((item) => item.id == slot.id) + 1;
    final sentToday = _sentTodayCount(now);
    final messageId = _scheduledMessageIdFor(slot, target.session.id);
    _log(
      '每日随机机会开始决策：原定 ${_clock(slot.scheduledAt)}，'
      '第 $opportunityIndex/${dateSlots.length} 次，今天已主动发送 $sentToday 条，'
      'slot=${slot.id}，messageId=$messageId',
    );

    // 崩溃恢复/旧状态重复 pending 的幂等兜底：如果这条槽位对应的确定性
    // 消息已经在数据库中，直接标记为已发送，不再调用 AI、不重复写入。
    if (await _scheduledMessageAlreadyExists(messageId)) {
      slot
        ..status = _sent
        ..processedAt = now
        ..nextAttemptAt = null;
      _log('槽位 ${slot.id} 对应消息已存在，跳过重复补发决策');
      if (!_sentController.isClosed) {
        _sentController.add(target.session.id);
      }
      return;
    }

    try {
      final decision = await const ProactiveDecisionService().decide(
        card: target.card,
        session: target.session,
        scheduledAt: slot.scheduledAt,
        opportunityIndex: opportunityIndex,
        dailyOpportunityCount: dateSlots.length,
        sentToday: sentToday,
        now: now,
      );

      _log(
        '每日随机 AI 决策结果：send=${decision.shouldSend}，'
        'reason="${_oneLine(decision.reason, 300)}"，'
        'message="${_oneLine(decision.message ?? '', 300)}"',
      );

      if (!_state.enabled) {
        _log('每日随机决策已返回，但主动联系开关在请求期间被关闭，丢弃结果');
        return;
      }

      if (decision.shouldSend) {
        final messageText = decision.message!.trim();
        final message = ChatMessage(messageId)
          ..sessionId = target.session.id
          ..role = 'assistant'
          ..content = messageText
          ..timestamp = DateTime.now();
        await IsarStorageService.saveMessage(message);
        slot
          ..status = _sent
          ..processedAt = now
          ..nextAttemptAt = null;
        debugPrint('主动消息已发送: ${target.card.name} -> $messageText');
        _log(
          '每日随机主动消息已写入会话 ${target.session.id}：'
          '"${_oneLine(messageText, 500)}"（slot=${slot.id}，messageId=$messageId）',
        );
        if (!_appInForeground) {
          await _showNotification(target.card.name, messageText);
        }
        if (!_sentController.isClosed) {
          _sentController.add(target.session.id);
        }
        if (!_messageCreatedController.isClosed) {
          _messageCreatedController.add(message);
        }
      } else {
        slot
          ..status = _skipped
          ..processedAt = now
          ..nextAttemptAt = null;
        debugPrint('主动消息跳过: ${decision.reason}');
      }
    } catch (e, stack) {
      slot.attempts += 1;
      debugPrint('主动消息决策失败（第 ${slot.attempts} 次）: $e');
      _log(
        '每日随机决策失败（第 ${slot.attempts}/$_maxAttempts 次）：$e\n'
        '${stack.toString().split('\n').take(8).join('\n')}',
      );
      if (slot.attempts >= _maxAttempts) {
        slot
          ..status = _failed
          ..processedAt = now
          ..nextAttemptAt = null;
      } else {
        slot.nextAttemptAt = now.add(_retryDelay);
      }
      _log(
        '每日随机失败处理：${slot.attempts >= _maxAttempts ? '达到重试上限，标记失败' : '${_retryDelay.inMinutes} 分钟后重试'}',
      );
    }
  }

  int _sentTodayCount(DateTime now) {
    final todayKey = _dateKey(now);
    final scheduledSent = _state.slots
        .where((item) => item.dateKey == todayKey && item.status == _sent)
        .length;
    final idleSent = _state.idleSentDateKey == todayKey
        ? _state.idleSentCount
        : 0;
    return scheduledSent + idleSent;
  }

  void _recordIdleSent(DateTime now) {
    final todayKey = _dateKey(now);
    if (_state.idleSentDateKey != todayKey) {
      _state.idleSentDateKey = todayKey;
      _state.idleSentCount = 0;
    }
    _state.idleSentCount += 1;
  }

  /// 陪伴页连续挂机触发的主动联系决策。AI 先按需调用工具，再决定是否发送；
  /// 发送后作为 assistant 消息写入同一个共享会话，陪伴页会立即刷新。
  Future<void> _processIdleDecision(_ProactiveTarget target) async {
    final now = DateTime.now();
    final startedAt = _idlePresenceStartedAt ?? now;
    final idleDuration = now.difference(startedAt);
    _idleRound += 1;
    final round = _idleRound;
    _log(
      '空闲 AI 决策开始：第 $round 次，已连续停留约 '
      '${idleDuration.inMinutes} 分钟，今天已主动发送 ${_sentTodayCount(now)} 条，'
      '角色=${target.card.name}，模型=${target.session.apiSource}',
    );
    try {
      final decision = await const ProactiveDecisionService().decide(
        card: target.card,
        session: target.session,
        scheduledAt: now,
        opportunityIndex: round,
        dailyOpportunityCount: 0,
        sentToday: _sentTodayCount(now),
        now: now,
        trigger: ProactiveDecisionTrigger.companionIdle,
        idleDuration: idleDuration,
      );

      _log(
        '空闲 AI 决策结果：send=${decision.shouldSend}，'
        'reason="${_oneLine(decision.reason, 300)}"，'
        'message="${_oneLine(decision.message ?? '', 300)}"',
      );

      if (!_state.enabled || !_canRunIdle) {
        debugPrint('用户已离开陪伴页、开始聊天或关闭主动联系，取消本次空闲主动消息');
        _log('空闲决策已返回但发送被取消：${_idleBlockReason()}');
        return;
      }

      if (decision.shouldSend) {
        final messageText = decision.message!.trim();
        final message = ChatMessage(DateTime.now().microsecondsSinceEpoch)
          ..sessionId = target.session.id
          ..role = 'assistant'
          ..content = messageText
          ..timestamp = DateTime.now();
        await IsarStorageService.saveMessage(message);
        _recordIdleSent(DateTime.now());
        debugPrint('陪伴页空闲主动消息已发送: ${target.card.name} -> $messageText');
        _log(
          '空闲主动消息已写入会话 ${target.session.id}：'
          '"${_oneLine(messageText, 500)}"，今天空闲已发送 ${_state.idleSentCount} 条',
        );
        _log('发出主动消息刷新事件：监听者=${_sentController.hasListener ? '有' : '无'}');
        if (!_sentController.isClosed) {
          _sentController.add(target.session.id);
        }
        if (!_messageCreatedController.isClosed) {
          _messageCreatedController.add(message);
        }
      } else {
        debugPrint('陪伴页空闲主动消息跳过: ${decision.reason}');
        _log('空闲决策选择不发送，原因：${_oneLine(decision.reason, 500)}');
      }
    } catch (e, stack) {
      debugPrint('陪伴页空闲主动决策失败: $e');
      _log(
        '空闲 AI 决策失败：$e\n'
        '${stack.toString().split('\n').take(10).join('\n')}',
      );
    }
  }

  Future<void> _showNotification(String roleName, String body) async {
    try {
      await NotificationService().showReminder(
        id: DateTime.now().millisecondsSinceEpoch % 0x7FFFFFFF,
        title: '来自 $roleName',
        body: body,
      );
    } catch (e) {
      debugPrint('主动消息通知失败: $e');
    }
  }

  Future<void> _pruneHistory() async {
    final cutoff = DateTime.now().subtract(_historyRetention);
    final cutoffKey = _dateKey(cutoff);
    _state.slots.removeWhere(
      (slot) =>
          slot.status != _pending &&
          (slot.processedAt == null || slot.processedAt!.isBefore(cutoff)),
    );
    _state.plannedDates.removeWhere((date) => date.compareTo(cutoffKey) < 0);
  }

  void _scheduleNextTimer() {
    _timer?.cancel();
    _timer = null;
    if (!_state.enabled) return;

    DateTime? next;
    for (final slot in _state.slots) {
      if (slot.status != _pending) continue;
      final at = _effectiveTime(slot);
      if (next == null || at.isBefore(next)) next = at;
    }
    final now = DateTime.now();
    final nextMidnight = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(const Duration(days: 1));
    if (next == null || nextMidnight.isBefore(next)) next = nextMidnight;

    var delay = next.difference(now);
    if (delay.isNegative) delay = const Duration(milliseconds: 500);
    _timer = Timer(delay, () {
      unawaited(_checkNow());
    });
  }

  /// 仅用于测试/应用退出时清理；正常单例生命周期无需调用。
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _timer = null;
    _idleTimer?.cancel();
    _idleTimer = null;
    if (!_sentController.isClosed) unawaited(_sentController.close());
    if (!_messageCreatedController.isClosed) {
      unawaited(_messageCreatedController.close());
    }
    revision.dispose();
  }
}
