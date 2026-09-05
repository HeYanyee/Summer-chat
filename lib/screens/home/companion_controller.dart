import 'dart:async';

import 'package:flutter/foundation.dart';
import '../../models/chat_message.dart';
import '../../models/chat_session.dart';
import '../../models/character_card.dart';
import '../../services/api_service.dart';
import '../../services/storage_service.dart';
import '../../services/voice_service.dart';

/// 陪伴页聊天控制器
///
/// - 与绑定角色的「角色聊天页」共享同一会话历史（card.session），
///   两个入口看到的是同一场对话，上下文一致；
/// - 订阅数据库消息变化，角色聊天页产生的新消息会自动同步到陪伴页；
/// - 轻量对话：不发起工具调用、不生成版本组，复用 [ApiService.sendMessageStream]；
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
    _messageSubscription?.cancel();
    _messageSubscription = null;
    _characterCard = null;
    _session = null;
    _messages = [];
    final id = _boundCharacterId;
    if (id != null && id != 0) {
      final card = await IsarStorageService.getCharacterCardById(id);
      if (card != null && card.session != 0) {
        final session = await IsarStorageService.getSession(card.session);
        if (session != null) {
          _characterCard = card;
          _session = session;
          _messages = await IsarStorageService.getMessages(session.id);
          _subscribeMessages(session.id);
        }
      }
    }
    notifyListeners();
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
        _messages = await IsarStorageService.getMessages(session.id);
        notifyListeners();
      }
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

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _messageSubscription = null;
    super.dispose();
  }

  /// 从数据库重新加载消息（角色聊天页可能有新消息）
  Future<void> loadMessages() async {
    final session = _session;
    if (session == null) return;
    _messages = await IsarStorageService.getMessages(session.id);
    notifyListeners();
  }

  /// 发送消息：保存用户消息 → 流式获取回复 → 保存 → 按需自动朗读
  Future<void> sendMessage(String text) async {
    final session = _session;
    final card = _characterCard;
    if (session == null || card == null || text.trim().isEmpty) return;
    if (_isGenerating) return;

    _isGenerating = true;
    notifyListeners();

    try {
      // 1. 保存用户消息（与角色对话页相同：文本封装 time/text 结构，
      //    显示时由气泡剥离时间信息，仅展示 text）
      final userMsg = ChatMessage(DateTime.now().millisecondsSinceEpoch)
        ..sessionId = session.id
        ..content = '{time:${DateTime.now()},\ntext:${text.trim()}}'
        ..role = 'user'
        ..timestamp = DateTime.now();
      await IsarStorageService.saveMessage(userMsg);
      _messages.add(userMsg);
      notifyListeners();

      // 2. 构建上下文并发起流式回复（注入角色设定）
      final contextMessages = _buildContextMessages();
      session.characterCard = card;
      final stream = ApiService.sendMessageStream(
        messages: contextMessages,
        session: session,
      );

      String aiContent = '';
      ChatMessage? aiMessage;
      await for (final response in stream) {
        if (response.content != null) {
          aiContent += response.content!;
          if (aiMessage == null) {
            aiMessage = ChatMessage(DateTime.now().millisecondsSinceEpoch)
              ..sessionId = session.id
              ..role = 'assistant'
              ..content = aiContent
              ..timestamp = DateTime.now();
            _messages.add(aiMessage);
          } else {
            aiMessage.content = aiContent;
          }
          notifyListeners();
        }
      }

      // 3. 保存完整回复（id 为 0 时 saveMessage 自动分配）
      if (aiMessage != null && aiMessage.content.trim().isNotEmpty) {
        await IsarStorageService.saveMessage(aiMessage);
      } else if (aiMessage != null) {
        // 空回复：移除占位消息
        _messages.remove(aiMessage);
        notifyListeners();
      }

      // 4. 自动朗读（跟随角色卡开关；messageId 用最终保存的 id）
      // 朗读失败不影响回复本身，单独捕获
      final savedMessage = aiMessage;
      if (card.autoReadReply == true &&
          savedMessage != null &&
          savedMessage.content.trim().isNotEmpty) {
        try {
          await VoiceService().textToSpeech(
            savedMessage.content,
            savedMessage.id,
          );
        } catch (e) {
          debugPrint('陪伴自动朗读失败: $e');
        }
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
      _isGenerating = false;
      notifyListeners();
      // 生成期间被跳过的 watch 刷新在此补一次，确保 _messages 与数据库一致
      _loadMessagesSilently();
    }
  }

  /// 构建发送给 API 的上下文：
  /// - 排除 notice / 隐藏消息 / 空内容非工具 assistant 占位
  /// - 版本组只保留选中的版本
  /// - 按时间排序后截取最近 maxContextLength 条
  List<ChatMessage> _buildContextMessages() {
    final session = _session;
    if (session == null) return [];

    final filtered = _messages.where((m) {
      if (m.role == 'notice' || m.isHidden == true) return false;
      // 空内容非工具 assistant 消息为流式占位，不应进入上下文
      if (m.role == 'assistant' &&
          m.content.trim().isEmpty &&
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
