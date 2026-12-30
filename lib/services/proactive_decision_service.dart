import 'dart:convert';

import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../models/character_card.dart';
import '../models/tool.dart';
import 'api_service.dart';
import 'proactive_debug_log.dart';
import 'storage_service.dart';
import 'tools_service.dart';

class ProactiveDecisionResult {
  final bool shouldSend;
  final String? message;
  final String reason;

  const ProactiveDecisionResult({
    required this.shouldSend,
    this.message,
    required this.reason,
  });

  factory ProactiveDecisionResult.skip(String reason) =>
      ProactiveDecisionResult(shouldSend: false, reason: reason);
}

enum ProactiveDecisionTrigger { scheduled, companionIdle }

/// 每日随机主动联系的决策轮。
///
/// 使用临时消息上下文调用当前会话的聊天模型（不保存到会话），可选先调用
/// 当前会话已启用的工具（如天气、位置、时间、计算、网页搜索/抓取等），最后
/// 解析模型输出的 JSON 决定是否发送以及发送什么。
class ProactiveDecisionService {
  static const int maxToolRounds = 3;
  static const int maxDecisionMessageLength = 1000;

  /// set_timer 依赖聊天页会话上下文，主动联系决策轮不重复提供。
  static const Set<String> excludedToolNames = {'set_timer'};

  const ProactiveDecisionService();

  Future<ProactiveDecisionResult> decide({
    required CharacterCard card,
    required ChatSession session,
    required DateTime scheduledAt,
    required int sentToday,
    required DateTime now,
    int opportunityIndex = 0,
    int dailyOpportunityCount = 0,
    ProactiveDecisionTrigger trigger = ProactiveDecisionTrigger.scheduled,
    Duration? idleDuration,
  }) async {
    final originalIncludeThinking = session.includeThinking;
    session.characterCard = card;
    // 决策轮只需要短 JSON，避免深度思考拖慢响应并消耗额外 token。
    session.includeThinking = false;
    try {
      final history = await _loadVisibleHistory(session.id);
      final allMessages = await IsarStorageService.getMessages(session.id);
      final enabledTools = await ToolsService.getEnabledToolsForSession(
        session.id.toString(),
      );
      final tools = enabledTools
          .where((tool) => !excludedToolNames.contains(tool.name))
          .toList(growable: false);
      final allowedNames = tools.map((tool) => tool.name).toSet();
      ProactiveDebugLog.instance.add(
        'AI 决策上下文(${trigger.name})：角色=${card.name}，'
        '可见历史=${history.length} 条，可用工具='
        '[${tools.map((tool) => tool.name).join(', ')}]',
      );

      final working = <ChatMessage>[
        ...history,
        _buildDecisionPrompt(
          session: session,
          allMessages: allMessages,
          scheduledAt: scheduledAt,
          now: now,
          opportunityIndex: opportunityIndex,
          dailyOpportunityCount: dailyOpportunityCount,
          sentToday: sentToday,
          hasTools: tools.isNotEmpty,
          trigger: trigger,
          idleDuration: idleDuration,
        ),
      ];

      for (var round = 0; round <= maxToolRounds; round++) {
        final stream = ApiService.sendMessageStream(
          messages: List<ChatMessage>.of(working),
          session: session,
          tools: round < maxToolRounds && tools.isNotEmpty ? tools : null,
          includeThinking: false,
        );

        String content = '';
        List<ToolCall> toolCalls = const [];
        await for (final response in stream) {
          final chunk = response.content;
          if (chunk != null) content += chunk;
          final calls = response.toolCalls;
          if (calls != null && calls.isNotEmpty) toolCalls = calls;
        }

        if (toolCalls.isNotEmpty && round < maxToolRounds) {
          ProactiveDebugLog.instance.add(
            'AI 决策第 ${round + 1} 轮请求工具：'
            '${toolCalls.map((call) => '${call.name}(${_compactForLog(call.arguments.toString(), 300)})').join('；')}',
          );
          working.addAll(
            await _executeToolCalls(
              toolCalls,
              sessionId: session.id,
              allowedNames: allowedNames,
            ),
          );
          continue;
        }
        if (toolCalls.isNotEmpty) {
          ProactiveDebugLog.instance.add('AI 决策工具调用轮数达到上限，本次不发送');
          return ProactiveDecisionResult.skip('工具调用轮数已达到上限');
        }
        ProactiveDebugLog.instance.add(
          'AI 决策第 ${round + 1} 轮原始输出：${_compactForLog(content, 1200)}',
        );
        return _parseDecision(content);
      }
      return ProactiveDecisionResult.skip('没有产生有效决策');
    } finally {
      session.includeThinking = originalIncludeThinking;
    }
  }

  Future<List<ChatMessage>> _loadVisibleHistory(int sessionId) async {
    final all = await IsarStorageService.getMessages(sessionId);
    final visible = all
        .where(
          (m) =>
              m.isHidden != true &&
              (m.role == 'user' || m.role == 'assistant') &&
              m.content.trim().isNotEmpty,
        )
        .toList();

    final chosen = <String, ChatMessage>{};
    for (final message in visible) {
      final group = message.versionGroup;
      if (group != null && message.isChosen) chosen[group] = message;
    }
    visible.removeWhere(
      (m) => m.versionGroup != null && chosen[m.versionGroup] != m,
    );
    visible.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    // 决策只需要最近语境，不把完整长上下文全部再发送一次。
    const maxHistory = 20;
    if (visible.length > maxHistory) {
      return visible.sublist(visible.length - maxHistory);
    }
    return visible;
  }

  ChatMessage _buildDecisionPrompt({
    required ChatSession session,
    required List<ChatMessage> allMessages,
    required DateTime scheduledAt,
    required DateTime now,
    required int opportunityIndex,
    required int dailyOpportunityCount,
    required int sentToday,
    required bool hasTools,
    required ProactiveDecisionTrigger trigger,
    Duration? idleDuration,
  }) {
    final isIdle = trigger == ProactiveDecisionTrigger.companionIdle;
    final late = isIdle ? Duration.zero : now.difference(scheduledAt);
    final lateText = !isIdle && late.inMinutes >= 1
        ? '该时间点已经过去约 ${late.inMinutes} 分钟，现在是一次补发判定。'
        : '';

    String? lastUserAt;
    for (final message in allMessages.reversed) {
      if (message.role == 'user' && message.isHidden != true) {
        final minutes = now.difference(message.timestamp).inMinutes;
        lastUserAt = minutes < 0 ? '刚刚' : '约 $minutes 分钟前';
        break;
      }
    }

    final content = StringBuffer()
      ..writeln('[系统内部主动联系判定请求，不是用户发言]')
      ..writeln('当前本地时间：${_formatDateTime(now)}（${_weekday(now)}）');

    if (isIdle) {
      final minutes = idleDuration?.inMinutes ?? 0;
      content
        ..writeln(
          '触发场景：用户已经连续停留在陪伴页挂机约 $minutes 分钟，'
          '目前没有切换本应用的其他页面，也没有切到其他应用。',
        )
        ..writeln('这是本次挂机期间的第 $opportunityIndex 次空闲主动联系机会。')
        ..writeln('用户并没有发来新消息；是否打破安静，取决于你此刻是否有自然、合适的表达。');
    } else {
      content
        ..writeln('本次是今天的第 $opportunityIndex/$dailyOpportunityCount 个随机主动联系机会。')
        ..writeln('原定时间：${_formatDateTime(scheduledAt)}。$lateText');
    }

    content
      ..writeln('今天已经主动发送：$sentToday 条。')
      ..writeln(lastUserAt == null ? '当前会话还没有用户消息。' : '用户最近一条消息：$lastUserAt。')
      ..writeln(
        hasTools
            ? '你在本轮可以先调用可用工具（如搜索、天气、时间、位置、计算、网页抓取等）获取信息或执行操作，再作决定。'
            : '本轮没有可用工具。',
      )
      ..writeln(
        '请以你角色本人的身份，结合最近对话、当前时间、用户是否刚互动、'
        '是否有值得分享或关心的事情，判断现在是否适合主动给用户发一条消息。',
      )
      ..writeln(
        '原则：不要为了完成任务而发；不要打扰；不要重复；不要提及系统、随机、'
        '判定、补发、挂机等机制；不要发空洞的“在吗”。如果用户刚聊过或没有合适的理由，'
        '请选择不发送。若决定发送，内容应自然、简短、符合你的人设。',
      )
      ..writeln(
        '最终只输出一个 JSON 对象，不要输出 Markdown 代码块或其他文字：'
        '{"send": true 或 false, "message": "send=true 时的消息内容，否则为空字符串", '
        '"reason": "简短原因"}',
      );

    return ChatMessage.createUserMessage(
      id: DateTime.now().millisecondsSinceEpoch + 7919,
      sessionId: session.id,
      content: content.toString().trimRight(),
      timestamp: now,
    );
  }

  Future<List<ChatMessage>> _executeToolCalls(
    List<ToolCall> calls, {
    required int sessionId,
    required Set<String> allowedNames,
  }) async {
    final messages = <ChatMessage>[];
    final stamp = DateTime.now().microsecondsSinceEpoch;
    for (var i = 0; i < calls.length; i++) {
      final call = calls[i];
      messages.add(
        ChatMessage.createToolCallMessage(
          id: stamp + i,
          sessionId: sessionId,
          toolCallId: call.id,
          toolName: call.name,
          arguments: call.parsedArguments,
          timestamp: DateTime.now(),
        ),
      );
    }

    for (var i = 0; i < calls.length; i++) {
      final call = calls[i];
      ToolResponse response;
      if (!allowedNames.contains(call.name)) {
        ProactiveDebugLog.instance.add(
          'AI 请求未提供的工具：${call.name}(${_compactForLog(call.arguments.toString(), 300)})',
        );
        response = ToolResponse(
          toolCallId: call.id,
          content: '当前主动联系决策轮未提供工具：${call.name}',
          isError: true,
        );
      } else {
        // 流式 ApiResponse 里的 arguments 是 JSON 字符串；正常聊天中
        // ToolCallHandler 会先解析成 Map 再交给 ToolsService，这里同样处理。
        final parsedCall = ToolCall(
          id: call.id,
          name: call.name,
          arguments: call.parsedArguments,
          type: call.type,
          index: call.index,
        );
        ProactiveDebugLog.instance.add(
          'AI 调用工具 ${parsedCall.name}：${_compactForLog(parsedCall.arguments.toString(), 500)}',
        );
        response = await ToolsService.executeToolCall(parsedCall);
      }
      ProactiveDebugLog.instance.add(
        'AI 工具 ${call.name} 返回${response.isError ? '错误' : '成功'}：'
        '${_compactForLog(response.content, 400)}',
      );
      messages.add(
        ChatMessage.createToolResponseMessage(
          id: stamp + 1000 + i,
          sessionId: sessionId,
          toolCallId: call.id,
          content: response.content,
          isError: response.isError,
          timestamp: DateTime.now(),
        ),
      );
    }
    return messages;
  }

  static String _stripThinking(String text) {
    return text
        .replaceAll(RegExp(r'<thinking>[\s\S]*?</thinking>'), '')
        .replaceAll(RegExp(r'<think>[\s\S]*?</think>'), '')
        .trim();
  }

  ProactiveDecisionResult _parseDecision(String raw) {
    final text = _stripThinking(raw);
    if (text.isEmpty) {
      return ProactiveDecisionResult.skip('模型没有返回决策内容');
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {
      // 兼容被 Markdown 代码块或前后说明文字包裹的 JSON。
      final start = text.indexOf('{');
      final end = text.lastIndexOf('}');
      if (start >= 0 && end > start) {
        try {
          decoded = jsonDecode(text.substring(start, end + 1));
        } catch (_) {
          decoded = null;
        }
      }
    }
    if (decoded is! Map) {
      return ProactiveDecisionResult.skip('模型未返回有效的 JSON 决策');
    }

    final map = decoded.cast<String, dynamic>();
    final rawSend = map['send'] ?? map['should_send'];
    final shouldSend =
        rawSend == true || rawSend?.toString().toLowerCase() == 'true';
    final reason = (map['reason'] ?? '').toString().trim();
    if (!shouldSend) {
      return ProactiveDecisionResult.skip(
        reason.isEmpty ? 'AI 决定本次不发送' : reason,
      );
    }

    var message = (map['message'] ?? '').toString().trim();
    if (message.isEmpty) {
      return ProactiveDecisionResult.skip('AI 决定发送但消息内容为空');
    }
    if (message.length > maxDecisionMessageLength) {
      message = message.substring(0, maxDecisionMessageLength).trimRight();
    }
    return ProactiveDecisionResult(
      shouldSend: true,
      message: message,
      reason: reason.isEmpty ? 'AI 决定主动发送' : reason,
    );
  }

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');

  static String _compactForLog(String text, int maxLength) {
    final compact = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compact.length <= maxLength) return compact;
    return '${compact.substring(0, maxLength)}…';
  }

  static String _formatDateTime(DateTime value) =>
      '${value.year}-${_twoDigits(value.month)}-${_twoDigits(value.day)} '
      '${_twoDigits(value.hour)}:${_twoDigits(value.minute)}';

  static String _weekday(DateTime value) =>
      const ['周一', '周二', '周三', '周四', '周五', '周六', '周日'][value.weekday - 1];
}
