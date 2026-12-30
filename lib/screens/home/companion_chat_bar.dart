import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../models/chat_message.dart';
import '../../models/character_card.dart';
import '../../services/message_parser.dart';
import '../../services/voice_service.dart';
import '../../utils/constants.dart';
import '../../widgets/chat_bubble.dart';
import 'companion_controller.dart';
import 'companion_settings_page.dart';

/// 陪伴页底部聊天栏
///
/// 布局（自下而上）：
/// - 消息气泡区：最近一轮对话（user + assistant），可收起/展开
/// - 输入行：设置按钮 | 输入框 | 发送按钮
/// - 未绑定角色时显示引导文案与「去设置」入口
///
/// 展开/收起状态由 HomePage 管理（受控组件，[bubblesExpanded] +
/// [onBubblesExpandedChanged]）。
class CompanionChatBar extends StatefulWidget {
  /// 气泡区是否展开（由 HomePage 管理）
  final bool bubblesExpanded;

  /// 展开/收起状态变化回调
  final ValueChanged<bool>? onBubblesExpandedChanged;

  const CompanionChatBar({
    super.key,
    required this.bubblesExpanded,
    this.onBubblesExpandedChanged,
  });

  @override
  State<CompanionChatBar> createState() => _CompanionChatBarState();
}

class _CompanionChatBarState extends State<CompanionChatBar> {
  final TextEditingController _textController = TextEditingController();

  /// 陪伴页气泡区的独立滚动控制器。
  ///
  /// 不能依赖 PrimaryScrollController：MainScreen 的 IndexedStack 中多个
  /// Tab 的滚动视图也接入了同一个 PrimaryScrollController。展开对话时
  /// 新增的 SingleChildScrollView 会让 Scrollbar 在 PrimaryScrollController
  /// 上看到多个 ScrollPosition，触发
  /// "The PrimaryScrollController is attached to more than one ScrollPosition"。
  /// 给 Scrollbar 和 SingleChildScrollView 绑定同一个专用 controller，
  /// 并显式关闭 primary，避免与其他页面的滚动位置互相干扰。
  final ScrollController _bubbleScrollController = ScrollController();
  late final CompanionController _controller;
  String? _lastExchangeSignature;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<CompanionController>();
    _controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollBubbleToLatest(),
    );
  }

  void _onControllerChanged() {
    final exchange = _controller.lastExchange;
    final signature = exchange
        .map(
          (message) =>
              '${message.id}:${message.role}:'
              '${message.timestamp.microsecondsSinceEpoch}:${message.content.hashCode}',
        )
        .join('|');
    final exchangeChanged = signature != _lastExchangeSignature;
    _lastExchangeSignature = signature;
    if (mounted) setState(() {});
    if (exchangeChanged && widget.bubblesExpanded) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollBubbleToLatest(),
      );
    }
  }

  /// 新消息（包括主动消息）到来后滚动到气泡区底部；否则长对话中新增的
  /// assistant 气泡可能位于当前视口之外，看起来像「陪伴页没有显示消息」。
  void _scrollBubbleToLatest() {
    if (!mounted || !_bubbleScrollController.hasClients) return;
    final position = _bubbleScrollController.position;
    final target = position.maxScrollExtent;
    if (position.pixels >= target - 1) return;
    unawaited(
      _bubbleScrollController
          .animateTo(
            target,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
          )
          .catchError((_) {}),
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _textController.dispose();
    _bubbleScrollController.dispose();
    super.dispose();
  }

  void _toggleBubbles() {
    final willExpand = !widget.bubblesExpanded;
    if (willExpand) {
      // 每次展开气泡都重新从存储读取绑定角色卡、共享会话和消息，避免
      // 陪伴页长时间保留旧角色卡/旧会话导致对话不刷新。
      unawaited(_controller.reloadBoundCharacterOnExpand());
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollBubbleToLatest(),
      );
    }
    widget.onBubblesExpandedChanged?.call(willExpand);
  }

  void _openSettings() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const CompanionSettingsPage()));
  }

  Future<void> _send() async {
    final text = _textController.text;
    if (text.trim().isEmpty || _controller.isGenerating) return;
    _textController.clear();
    try {
      await _controller.sendMessage(text);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('回复失败: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final card = controller.characterCard;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      // 底部间距条件化：
      // - 键盘弹出时聊天栏已整体上移到键盘上方（HomePage 按 viewInsets
      //   定位），此时 Scaffold extendBody 注入的 padding.bottom（底部
      //   导航栏高度 64）不能再垫进来，否则输入框与键盘之间出现空隙；
      // - 键盘收起时按该 padding 留白，内容保持在底部导航栏上方
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom == 0
              ? MediaQuery.of(context).padding.bottom
              : 0,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (controller.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              )
            else if (!controller.isBound)
              _buildUnboundHint()
            else ...[
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                child: widget.bubblesExpanded
                    ? _buildBubbleArea(card!)
                    // 折叠后仍保留可展开的标题条（否则没有入口重新展开）
                    : _buildCollapsedHeader(),
              ),
              _buildInputRow(card!),
            ],
          ],
        ),
      ),
    );
  }

  /// 未绑定角色时的引导
  Widget _buildUnboundHint() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome, color: AppColors.primary, size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              '尚未绑定陪伴角色，绑定后即可与 TA 聊天',
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ),
          TextButton(onPressed: _openSettings, child: const Text('去设置')),
        ],
      ),
    );
  }

  /// 折叠状态下的标题条（提供重新展开的入口）
  Widget _buildCollapsedHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 8, 2),
      child: Row(
        children: [
          const Text(
            '最近对话',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const Spacer(),
          IconButton(
            visualDensity: VisualDensity.compact,
            iconSize: 18,
            tooltip: '展开对话',
            icon: const Icon(Icons.keyboard_arrow_up),
            onPressed: _toggleBubbles,
          ),
        ],
      ),
    );
  }

  /// 气泡区：最近一轮对话（样式与对话页 ChatBubble 保持一致）
  Widget _buildBubbleArea(CharacterCard card) {
    final exchange = _controller.lastExchange;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.5,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 标题行 + 收起按钮
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
            child: Row(
              children: [
                const Text(
                  '最近对话',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  iconSize: 18,
                  tooltip: '收起对话',
                  icon: const Icon(Icons.keyboard_arrow_down),
                  onPressed: _toggleBubbles,
                ),
              ],
            ),
          ),
          if (exchange.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '和 ${card.name} 打个招呼吧～',
                  style: const TextStyle(fontSize: 14, color: Colors.black54),
                ),
              ),
            )
          else
            // 浅灰背景模拟对话页聊天区底色，突出气泡层次
            Flexible(
              child: Container(
                margin: const EdgeInsets.fromLTRB(8, 2, 8, 4),
                padding: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Scrollbar(
                  controller: _bubbleScrollController,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _bubbleScrollController,
                    primary: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      // 关键：子项拉伸到背景全宽，气泡内部再按 end/start 左右对齐，
                      // 否则 Column 默认 center 会让气泡居中
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final msg in exchange) _buildCompanionBubble(msg),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  /// 与对话页 ChatBubble 视觉一致的迷你气泡
  /// （复用 ChatBubble.roleColors 颜色表、相同圆角/内边距/语音按钮/时间戳；
  /// 用户消息同样剥离 {time:...,text:...} 封装，仅展示 text）
  Widget _buildCompanionBubble(ChatMessage msg) {
    final isUser = msg.role == 'user';
    final colors =
        ChatBubble.roleColors[msg.role] ?? ChatBubble.roleColors['assistant']!;
    final bubbleColor = colors['bubble']!;
    final textColor = colors['text']!;
    var clean = _stripThinking(MessageParser.getDisplayContent(msg));
    if (isUser) {
      // 与 ChatBubble._buildContent 相同：屏蔽 {time:...} 时间信息
      final reg = RegExp(r'^\{.*?text:(.*)\}$', dotAll: true);
      final match = reg.firstMatch(clean);
      if (match != null) clean = match.group(1)!.trim();
    }
    final time = DateFormat('HH:mm').format(msg.timestamp);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Column(
        crossAxisAlignment: isUser
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          // 消息内容气泡（样式对齐 ChatBubble）
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.7,
                ),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: isUser
                        ? const Radius.circular(16)
                        : const Radius.circular(4),
                    bottomRight: isUser
                        ? const Radius.circular(4)
                        : const Radius.circular(16),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Text(
                    clean.isEmpty ? '(无内容)' : clean,
                    // 用户与助手气泡均完整显示，不截断
                    style: TextStyle(color: textColor, fontSize: 15),
                  ),
                ),
              ),
              // 语音播放按钮（仅助手消息，样式同 ChatBubble）
              if (!isUser)
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: _buildVoiceButton(clean, msg.id),
                ),
            ],
          ),
          // 时间戳（样式同 ChatBubble）
          Padding(
            padding: const EdgeInsets.only(top: 2, right: 6, left: 6),
            child: Text(
              time,
              style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
            ),
          ),
        ],
      ),
    );
  }

  /// 语音播放按钮：与 ChatBubble 相同的右下角浅灰小图标
  Widget _buildVoiceButton(String clean, int messageId) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: () async {
          if (clean.isNotEmpty) {
            try {
              await VoiceService().textToSpeechWithLipSync(clean, messageId);
            } catch (e) {
              debugPrint('陪伴朗读失败: $e');
              if (!mounted) return;
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('朗读失败: $e')));
            }
          }
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(4),
          child: Icon(Icons.volume_up, size: 16, color: Colors.grey.shade400),
        ),
      ),
    );
  }

  /// 剥离思考标签
  String _stripThinking(String text) {
    return text
        .replaceAll(RegExp(r'<thinking>[\s\S]*?</thinking>'), '')
        .replaceAll(RegExp(r'<think>[\s\S]*?</think>'), '')
        .trim();
  }

  /// 输入行
  Widget _buildInputRow(CharacterCard card) {
    final name = card.name;
    final generating = _controller.isGenerating;

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: '陪伴设置',
            icon: const Icon(Icons.settings_outlined, color: Colors.grey),
            onPressed: _openSettings,
          ),
          Expanded(
            child: TextField(
              controller: _textController,
              minLines: 1,
              maxLines: 3,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: '和 $name 聊聊...',
                isDense: true,
                filled: true,
                fillColor: Colors.grey.withValues(alpha: 0.15),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          generating
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                )
              : IconButton(
                  tooltip: '发送',
                  icon: const Icon(Icons.send, color: AppColors.primary),
                  onPressed: _send,
                ),
        ],
      ),
    );
  }
}
