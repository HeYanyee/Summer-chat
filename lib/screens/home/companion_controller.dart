import 'dart:async';

import 'package:flutter/widgets.dart';
import '../../chat/tool_call_handler.dart';
import '../../models/chat_message.dart';
import '../../models/chat_session.dart';
import '../../models/character_card.dart';
import '../../models/tool.dart';
import '../../services/api_service.dart';
import '../../services/storage_service.dart';
import '../../services/tools_service.dart';
import '../../services/voice_service.dart';
import '../../services/proactive_debug_log.dart';
import '../../services/proactive_message_service.dart';

/// 陪伴页聊天控制器
///
/// - 与绑定角色的「角色聊天页」共享同一会话历史（card.session），
///   两个入口看到的是同一场对话，上下文一致；
/// - 订阅数据库消息变化，角色聊天页产生的新消息会自动同步到陪伴页；
/// - 与角色聊天页共享会话上下文；会话开启工具时执行真实的工具调用循环；
/// - 回复完成后按角色卡 `autoReadReply` 开关自动 TTS 朗读（带动 Live2D 对口型）。
class CompanionController extends ChangeNotifier {
  CharacterCard? _characterCard;
  ChatSession? _session;
  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  bool _isGenerating = false;

  int? _boundCharacterId;

  /// 当前绑定会话的消息变化订阅（角色聊天页发消息时自动刷新）
  StreamSubscription<void>? _messageSubscription;
  Future<void>? _messageRefreshFuture;
  bool _messageRefreshPending = false;
  StreamSubscription<int>? _proactiveMessageSubscription;
  StreamSubscription<ChatMessage>? _proactiveMessageCreatedSubscription;
  Future<void> _proactiveAutoReadChain = Future<void>.value();
  int _bindingGeneration = 0;
  bool _reloadBindingAfterGeneration = false;

  CharacterCard? get characterCard => _characterCard;
  ChatSession? get session => _session;

  /// 全部消息（未排序，供内部使用）
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  bool get isLoading => _isLoading;
  bool get isGenerating => _isGenerating;
  bool get isBound => _characterCard != null && _session != null;

  /// 供 UI 展示的最近一轮对话（最后一条 user + 最后一条 assistant）
  List<ChatMessage> get lastExchange {
    // 与角色聊天页保持相同的版本筛选和时间排序，否则会把新 user
    // 与旧 assistant 拼成一轮对话，或者显示未选中的旧版本。
    final visibleMessages = _messages
        .where(
          (message) =>
              message.isHidden != true &&
              (message.role == 'user' || message.role == 'assistant'),
        )
        .toList();
    final chosenPerGroup = <String, ChatMessage>{};
    for (final message in visibleMessages) {
      if (message.versionGroup != null && message.isChosen) {
        chosenPerGroup[message.versionGroup!] = message;
      }
    }
    visibleMessages.removeWhere(
      (message) =>
          message.versionGroup != null &&
          chosenPerGroup[message.versionGroup] != message,
    );
    visibleMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    if (visibleMessages.isEmpty) return [];
    final lastMessage = visibleMessages.last;
    if (lastMessage.role == 'user') return [lastMessage];

    for (var index = visibleMessages.length - 2; index >= 0; index--) {
      if (visibleMessages[index].role == 'user') {
        return [visibleMessages[index], lastMessage];
      }
    }
    return [lastMessage];
  }

  Future<void> initialize() async {
    try {
      // 先订阅主动消息事件，再初始化 TTS/绑定：即使语音初始化较慢或失败，
      // 已写入会话的主动消息也能刷新陪伴页。
      _proactiveMessageSubscription ??= ProactiveMessageService().onMessageSent
          .listen(_onProactiveMessageSent);
      _proactiveMessageCreatedSubscription ??= ProactiveMessageService()
          .onMessageCreated
          .listen(_onProactiveMessageCreated);
      ProactiveDebugLog.instance.add('陪伴页已订阅主动消息发送事件');
      // 初始化 TTS 服务（陪伴页不经过聊天页 initState，需显式初始化，
      // 否则朗读/对口型相关功能拿不到 TTS 配置）
      await VoiceService().initialize();
      final storage = ToolStorageService();
      await storage.initialize();
      _boundCharacterId = await storage.loadCompanionCharacterId();
      await _loadBinding();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 根据绑定 id 加载角色卡与共享会话，并订阅该会话的消息变化
  Future<void> _loadBinding() async {
    // 快速连续刷新时只允许最后一次加载写回状态，避免旧查询结果覆盖新角色卡。
    final generation = ++_bindingGeneration;
    _messageSubscription?.cancel();
    _messageSubscription = null;
    _characterCard = null;
    _session = null;
    _messages = [];
    final id = _boundCharacterId;
    if (id != null && id != 0) {
      final card = await IsarStorageService.getCharacterCardById(id);
      if (generation != _bindingGeneration) return;
      if (card != null && card.session != 0) {
        final session = await IsarStorageService.getSession(card.session);
        if (generation != _bindingGeneration) return;
        if (session != null) {
          final messages = await IsarStorageService.getMessages(session.id);
          if (generation != _bindingGeneration) return;
          _characterCard = card;
          _session = session;
          _messages = messages;
          _subscribeMessages(session.id);
        }
      }
    }
    notifyListeners();
  }

  void _onProactiveMessageSent(int sessionId) {
    ProactiveDebugLog.instance.add(
      '陪伴页收到主动消息事件：目标会话=$sessionId，当前绑定会话=${_session?.id}，'
      '正在生成=$_isGenerating',
    );
    if (_session?.id != sessionId) return;
    unawaited(_refreshAfterProactiveMessage(sessionId));
  }

  void _onProactiveMessageCreated(ChatMessage message) {
    if (_session?.id != message.sessionId) {
      ProactiveDebugLog.instance.add(
        '主动消息自动朗读跳过：会话不匹配（目标=${message.sessionId}，当前=${_session?.id}）',
      );
      return;
    }
    ProactiveDebugLog.instance.add(
      '陪伴页收到新主动消息自动朗读事件：messageId=${message.id}，'
      '内容=${_shortForLog(message.content)}',
    );
    // 串行执行，避免多条主动消息同时到来时互相打断播放。
    _proactiveAutoReadChain = _proactiveAutoReadChain.then(
      (_) => _autoReadProactiveMessage(message),
    );
  }

  Future<void> _autoReadProactiveMessage(ChatMessage message) async {
    try {
      if (_session?.id != message.sessionId) return;
      if (_isGenerating) {
        ProactiveDebugLog.instance.add('主动消息自动朗读跳过：正在生成普通回复');
        return;
      }
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      final appVisible =
          lifecycle == null ||
          lifecycle == AppLifecycleState.resumed ||
          lifecycle == AppLifecycleState.inactive;
      if (!appVisible) {
        ProactiveDebugLog.instance.add('主动消息自动朗读跳过：App不可见（${lifecycle.name}）');
        return;
      }
      // 角色卡的 autoReadReply 可能在陪伴页打开后被修改，朗读前重新读取。
      final card = await _refreshCharacterCard();
      if (card?.autoReadReply != true) {
        ProactiveDebugLog.instance.add('主动消息自动朗读跳过：角色卡 autoReadReply 未开启');
        return;
      }
      final content = message.content.trim();
      if (content.isEmpty) return;
      ProactiveDebugLog.instance.add(
        '主动消息自动朗读开始：messageId=${message.id}，'
        '内容=${_shortForLog(content)}',
      );
      try {
        await VoiceService().textToSpeechWithLipSync(content, message.id);
        ProactiveDebugLog.instance.add('主动消息自动朗读调用完成：messageId=${message.id}');
      } catch (e) {
        debugPrint('陪伴主动消息自动朗读失败: $e');
        ProactiveDebugLog.instance.add('主动消息自动朗读失败：$e');
      }
    } catch (e, stack) {
      ProactiveDebugLog.instance.add(
        '主动消息自动朗读异常：$e\n'
        '${stack.toString().split('\n').take(6).join('\n')}',
      );
    }
  }

  /// 主动消息写入后除数据库监听/合并刷新队列外，再做一次显式兜底读取。
  /// 避免 Isar watch 或刷新队列的竞态导致陪伴页仍保留旧 _messages。
  Future<void> _refreshAfterProactiveMessage(int sessionId) async {
    final beforeCount = _messages.length;
    await _loadMessagesSilently();
    if (_session?.id != sessionId || _isGenerating) return;
    try {
      final fresh = await IsarStorageService.getMessages(sessionId);
      if (_session?.id != sessionId || _isGenerating) return;
      _messages = fresh;
      notifyListeners();
      ProactiveDebugLog.instance.add(
        '陪伴页主动消息刷新完成：消息数 $beforeCount→${fresh.length}，'
        '最后一条=${fresh.isEmpty ? '无' : '${fresh.last.role}:${_shortForLog(fresh.last.content)}'}',
      );
    } catch (e) {
      ProactiveDebugLog.instance.add('陪伴页主动消息兜底刷新失败：$e');
    }
  }

  static String _shortForLog(String text, [int maxLength = 120]) {
    final compact = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compact.length <= maxLength) return compact;
    return '${compact.substring(0, maxLength)}…';
  }

  /// 订阅消息集合变化：角色聊天页新增/修改消息时自动刷新，
  /// 使陪伴页「最近对话」与角色对话页保持同步。
  void _subscribeMessages(int sessionId) {
    IsarStorageService.database.then((isar) {
      // 订阅前确认绑定未切换（防止竞态）
      if (_session?.id != sessionId) return;
      _messageSubscription?.cancel();
      // isar_plus 同步 API 的 QueryBuilder 不支持 watchLazy，
      // 使用集合级 watchLazy（list_page 同款），回调内只刷新绑定会话
      _messageSubscription = isar.chatMessages.watchLazy().listen((_) {
        _scheduleMessagesRefresh();
      });
    });
  }

  /// 合并数据库连续变更，串行读取，避免旧查询结果覆盖新消息。
  void _scheduleMessagesRefresh() {
    _messageRefreshPending = true;
    _messageRefreshFuture ??= _refreshMessagesFromStorage();
  }

  Future<void> _refreshMessagesFromStorage() async {
    try {
      while (_messageRefreshPending) {
        _messageRefreshPending = false;
        if (_isGenerating) continue;

        final session = _session;
        if (session == null) continue;
        final generation = _bindingGeneration;
        final messages = await IsarStorageService.getMessages(session.id);
        if (generation != _bindingGeneration ||
            _session?.id != session.id ||
            _isGenerating) {
          continue;
        }
        _messages = messages;
        notifyListeners();
      }
    } catch (e, stack) {
      ProactiveDebugLog.instance.add(
        '陪伴页消息刷新异常：$e\n${stack.toString().split('\n').take(6).join('\n')}',
      );
    } finally {
      _messageRefreshFuture = null;
      // 数据库事件可能在最后一次读取完成后到达，确保不会遗漏。
      if (_messageRefreshPending) {
        _scheduleMessagesRefresh();
      }
    }
  }

  /// 静默刷新消息（不改变加载状态）。
  /// 生成回复期间跳过：避免 watch 重建 _messages 时"吞掉"
  /// 流式中尚未保存的 assistant 消息（sendMessage 结束时会主动刷新）。
  Future<void> _loadMessagesSilently() async {
    _scheduleMessagesRefresh();
    await _messageRefreshFuture;
  }

  /// 重新绑定角色（设置页调用；传 null 表示解绑）
  Future<void> setCharacter(int? characterId) async {
    final storage = ToolStorageService();
    await storage.initialize();
    await storage.saveCompanionCharacterId(characterId);
    _boundCharacterId = characterId;
    await _loadBinding();
  }

  /// 每次展开「最近对话」托盘时调用：重新读取绑定 id、角色卡、共享会话和消息，
  /// 确保陪伴页持有最新的 CharacterCard（包括它指向的 session）。
  Future<void> reloadBoundCharacterOnExpand() async {
    if (_isGenerating) {
      _reloadBindingAfterGeneration = true;
      ProactiveDebugLog.instance.add('展开最近对话托盘：正在生成回复，延后重新持有角色卡');
      return;
    }
    ProactiveDebugLog.instance.add('展开最近对话托盘：重新读取并持有角色卡/会话/消息');
    try {
      final storage = ToolStorageService();
      await storage.initialize();
      _boundCharacterId = await storage.loadCompanionCharacterId();
      await _loadBinding();
      ProactiveDebugLog.instance.add(
        '展开最近对话托盘：已重新持有角色卡 '
        '${_characterCard?.name ?? '无绑定'}（id=${_characterCard?.id}，'
        'session=${_session?.id}），消息 ${_messages.length} 条',
      );
    } catch (e, stack) {
      ProactiveDebugLog.instance.add(
        '展开最近对话托盘重新持有角色卡失败：$e\n'
        '${stack.toString().split('\n').take(6).join('\n')}',
      );
      await _loadMessagesSilently();
    }
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _messageSubscription = null;
    _proactiveMessageSubscription?.cancel();
    _proactiveMessageSubscription = null;
    _proactiveMessageCreatedSubscription?.cancel();
    _proactiveMessageCreatedSubscription = null;
    super.dispose();
  }

  /// 从数据库重新加载消息（角色聊天页可能有新消息）
  Future<void> loadMessages() async {
    final session = _session;
    if (session == null) return;
    _messages = await IsarStorageService.getMessages(session.id);
    notifyListeners();
  }

  /// 从数据库刷新当前绑定角色/会话及消息。
  ///
  /// 用于从其他 Tab 回到陪伴页、展开最近对话时兜底同步；即使 Isar 的
  /// watch 事件在某些生命周期边界下漏掉，也能保证看到角色聊天页的新消息。
  Future<void> refreshMessagesFromStorage() async {
    final boundId = _boundCharacterId;
    if (boundId == null || boundId == 0) return;
    try {
      final card = await IsarStorageService.getCharacterCardById(boundId);
      if (card == null) return;
      if (card.session != _session?.id) {
        // 角色卡被重新导入/替换、会话 ID 改变时整体重新绑定。
        await _loadBinding();
        return;
      }
      await _loadMessagesSilently();
    } catch (e) {
      debugPrint('刷新陪伴页消息失败: $e');
    }
  }

  /// 发送消息：保存用户消息 → 流式获取回复 → 保存 → 按需自动朗读
  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    final session = _session;
    final card = _characterCard;
    if (session == null || card == null || trimmed.isEmpty) return;

    // 1. 保存用户消息（与角色对话页相同，文本封装 time/text 结构，
    //    显示时由气泡剥离时间信息，仅展示 text）
    final userMsg = ChatMessage(DateTime.now().millisecondsSinceEpoch)
      ..sessionId = session.id
      ..content = '{time:${DateTime.now()},\ntext:$trimmed}'
      ..role = 'user'
      ..timestamp = DateTime.now();
    await _sendMessageAndGenerate(userMsg);
  }

  /// 插入一条 system 消息作为玩家动作（如 Live2D 触碰），并请求角色回复。
  Future<void> sendSystemAction(String text) async {
    final trimmed = text.trim();
    final session = _session;
    final card = _characterCard;
    if (session == null || card == null || trimmed.isEmpty) return;

    final actionMsg = ChatMessage.createSystemMessage(
      id: DateTime.now().millisecondsSinceEpoch,
      sessionId: session.id,
      content: trimmed,
      timestamp: DateTime.now(),
    );
    await _sendMessageAndGenerate(actionMsg);
  }

  /// 保存一条消息（user 或 system 动作）→ 构建上下文 → 流式生成并保存
  /// assistant 回复 → 按角色卡设置自动朗读。
  Future<void> _sendMessageAndGenerate(ChatMessage outgoing) async {
    final session = _session;
    if (session == null || _characterCard == null) return;
    if (_isGenerating) return;

    _isGenerating = true;
    // 生成普通回复期间暂停陪伴页空闲主动联系，并在完成后重新从 5~10 分钟
    // 随机计时，避免主动消息与正常回复并发或紧接着打断用户。
    ProactiveMessageService().setCompanionBusy(true);
    notifyListeners();

    try {
      // 角色配置页保存后只会更新数据库，陪伴控制器持有的角色卡仍是旧对象。
      // 每次回复前重新读取，保证 autoReadReply、人设记忆等设置立即生效。
      var card = await _refreshCharacterCard() ?? _characterCard!;

      await IsarStorageService.saveMessage(outgoing);
      _messages.add(outgoing);
      notifyListeners();

      session.characterCard = card;
      final enabledTools = await ToolsService.getEnabledToolsForSession(
        session.id.toString(),
      );
      ProactiveDebugLog.instance.add(
        '陪伴页对话开始：模型=${session.apiSource}，可用工具='
        '[${enabledTools.map((tool) => tool.name).join(', ')}]',
      );
      final toolHandler = ToolCallHandler(
        session: session,
        onMessageAdded: _saveToolInternalMessage,
        onNotifyListeners: notifyListeners,
        onToolSessionUpdate: (_) async {},
      );
      final toolSession = ToolSession(
        id: 'companion_tool_${DateTime.now().microsecondsSinceEpoch}',
        chatSessionId: session.id.toString(),
        startTime: DateTime.now(),
      );

      ChatMessage? aiMessage;
      String? terminalError;
      // 与角色聊天页相同的 tool_calls 协议循环：把真实 tools 发送给模型，
      // 解析 tool_calls → 执行 → 将隐藏的工具调用/结果消息写入会话 → 再请求
      // 下一轮，直到模型给出最终文本。不能只在第一轮发送文本工具调用。
      for (var round = 0; round < ToolCallHandler.maxToolCallRounds; round++) {
        final contextMessages = await _buildContextMessages();
        final stream = ApiService.sendMessageStream(
          messages: contextMessages,
          session: session,
          tools: enabledTools,
        );
        String roundContent = '';
        List<ToolCall> toolCalls = const [];
        await for (final response in stream) {
          if (response.content != null) {
            roundContent += response.content!;
            if (aiMessage == null) {
              aiMessage = ChatMessage(DateTime.now().millisecondsSinceEpoch)
                ..sessionId = session.id
                ..role = 'assistant'
                ..content = roundContent
                ..timestamp = DateTime.now();
              _messages.add(aiMessage);
            } else {
              aiMessage.content = roundContent;
            }
            notifyListeners();
          }
          final calls = response.toolCalls;
          if (calls != null && calls.isNotEmpty) {
            toolCalls = calls;
          }
        }

        if (toolCalls.isEmpty) {
          break;
        }

        ProactiveDebugLog.instance.add(
          '陪伴页对话第 ${round + 1} 轮请求工具：'
          '${toolCalls.map((call) => call.name).join(', ')}',
        );
        // 工具调用轮里的文本只是中间内容，不应作为最终 assistant 气泡保存。
        if (aiMessage != null) {
          _messages.remove(aiMessage);
          aiMessage = null;
          notifyListeners();
        }

        final success = await toolHandler.handleToolCalls(
          toolCalls: toolCalls,
          toolSession: toolSession,
          roundNumber: round,
        );
        ProactiveDebugLog.instance.add(
          '陪伴页对话第 ${round + 1} 轮工具调用'
          '${success ? '完成' : '失败'}',
        );
        if (!success) {
          terminalError = '工具调用失败，已停止本次回复。';
          break;
        }
        if (round == ToolCallHandler.maxToolCallRounds - 1) {
          terminalError = '工具调用次数过多，已停止本次回复。';
        }
      }

      if (toolSession.status == ToolSessionStatus.executing) {
        toolSession.complete(aiMessage?.content ?? '');
      }
      if (terminalError != null && aiMessage == null) {
        aiMessage = ChatMessage(DateTime.now().millisecondsSinceEpoch)
          ..sessionId = session.id
          ..role = 'assistant'
          ..content = terminalError
          ..timestamp = DateTime.now();
        _messages.add(aiMessage);
        notifyListeners();
      }

      // 保存完整回复（id 为 0 时 saveMessage 自动分配）
      if (aiMessage != null && aiMessage.content.trim().isNotEmpty) {
        await IsarStorageService.saveMessage(aiMessage);
      } else if (aiMessage != null) {
        // 空回复：移除占位消息
        _messages.remove(aiMessage);
        notifyListeners();
      }

      // 自动朗读（跟随角色卡开关；messageId 用最终保存的 id）
      // 朗读失败不影响回复本身，单独捕获
      // 流式回复期间设置可能又被修改，这里再次读取最新值。
      card = await _refreshCharacterCard() ?? card;
      final savedMessage = aiMessage;
      if (card.autoReadReply == true &&
          savedMessage != null &&
          savedMessage.content.trim().isNotEmpty) {
        // 自动朗读可能包含 TTS 合成和元音分析，不应阻塞消息生成结束与
        // 数据库监听恢复；否则期间角色聊天页写入的新消息无法及时刷新。
        unawaited(
          VoiceService()
              .textToSpeechWithLipSync(savedMessage.content, savedMessage.id)
              .catchError((e) {
                debugPrint('陪伴自动朗读失败: $e');
              }),
        );
      }
    } catch (e) {
      debugPrint('陪伴对话出错: $e');
      // 回复失败时移除末尾的空 assistant 占位
      if (_messages.isNotEmpty &&
          _messages.last.role == 'assistant' &&
          _messages.last.content.trim().isEmpty) {
        _messages.removeLast();
      }
      notifyListeners();
      rethrow; // 由 UI 层提示错误
    } finally {
      ProactiveMessageService().setCompanionBusy(false);
      _isGenerating = false;
      notifyListeners();
      // 生成期间被跳过的 watch 刷新在此补一次，确保 _messages 与数据库一致
      if (_reloadBindingAfterGeneration) {
        _reloadBindingAfterGeneration = false;
        unawaited(reloadBoundCharacterOnExpand());
      } else {
        _loadMessagesSilently();
      }
    }
  }

  /// 从数据库重新读取当前绑定角色卡，更新内存中的 [_characterCard]。
  Future<CharacterCard?> _refreshCharacterCard() async {
    final current = _characterCard;
    if (current == null) return null;
    try {
      final latest = await IsarStorageService.getCharacterCardById(current.id);
      if (latest != null) {
        _characterCard = latest;
      }
      return _characterCard;
    } catch (e) {
      debugPrint('刷新陪伴角色配置失败: $e');
      return current;
    }
  }

  Future<void> _saveToolInternalMessage(ChatMessage message) async {
    await IsarStorageService.saveMessage(message);
    _messages.add(message);
    notifyListeners();
  }

  /// 构建发送给 API 的上下文：
  /// - 排除 notice 和空内容非工具 assistant 占位
  /// - 保留隐藏的 assistant(tool_calls) 与 tool 结果消息
  /// - 版本组只保留选中的版本
  /// - 按时间排序后截取最近 maxContextLength 条
  Future<List<ChatMessage>> _buildContextMessages() async {
    final session = _session;
    if (session == null) return [];

    final allMessages = await IsarStorageService.getMessages(session.id);
    final filtered = allMessages.where((m) {
      if (m.role == 'notice') return false;
      // 空内容非工具 assistant 消息为流式占位，不应进入上下文
      if (m.role == 'assistant' &&
          m.content.trim().isEmpty &&
          !m.isToolCall &&
          m.isToolSession != true) {
        return false;
      }
      return true;
    }).toList();

    // 版本组只保留选中的版本
    final Map<String?, ChatMessage> chosenPerGroup = {};
    for (final msg in filtered) {
      final groupId = msg.versionGroup;
      if (groupId == null) continue;
      if (msg.isChosen) chosenPerGroup[groupId] = msg;
    }
    final contextList = <ChatMessage>[];
    for (final msg in filtered) {
      if (msg.versionGroup == null) {
        contextList.add(msg);
      } else if (chosenPerGroup[msg.versionGroup] == msg) {
        contextList.add(msg);
      }
    }

    contextList.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final maxLen = session.maxContextLength;
    if (contextList.length > maxLen) {
      return contextList.sublist(contextList.length - maxLen);
    }
    return contextList;
  }
}
