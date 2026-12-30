import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../models/character_card.dart';
import '../../services/proactive_debug_log.dart';
import '../../services/proactive_message_service.dart';
import '../../services/storage_service.dart';
import '../../utils/constants.dart';
import 'companion_controller.dart';

/// 陪伴页设置：选择绑定到陪伴页（Home 底部聊天栏）的角色卡
class CompanionSettingsPage extends StatefulWidget {
  const CompanionSettingsPage({super.key});

  @override
  State<CompanionSettingsPage> createState() => _CompanionSettingsPageState();
}

class _CompanionSettingsPageState extends State<CompanionSettingsPage> {
  late final CompanionController _controller;
  List<CharacterCard> _cards = [];
  bool _loadingCards = true;
  late final ProactiveMessageService _proactiveService;
  bool _proactiveEnabled = false;
  int _proactiveTimes = 2;
  bool _proactiveBusy = false;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<CompanionController>();
    _controller.addListener(_onControllerChanged);
    _proactiveService = ProactiveMessageService();
    _proactiveService.revision.addListener(_onProactiveChanged);
    _loadProactiveSettings();
    _loadCards();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  void _onProactiveChanged() {
    if (!mounted) return;
    setState(() {
      _proactiveEnabled = _proactiveService.enabled;
      _proactiveTimes = _proactiveService.timesPerDay;
    });
  }

  Future<void> _loadProactiveSettings() async {
    await _proactiveService.initialize();
    if (!mounted) return;
    setState(() {
      _proactiveEnabled = _proactiveService.enabled;
      _proactiveTimes = _proactiveService.timesPerDay;
    });
  }

  Future<void> _loadCards() async {
    final cards = await IsarStorageService.getAllCharacterCards();
    if (!mounted) return;
    setState(() {
      _cards = cards;
      _loadingCards = false;
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _proactiveService.revision.removeListener(_onProactiveChanged);
    super.dispose();
  }

  Future<void> _bind(int? cardId) async {
    try {
      await _controller.setCharacter(cardId);
      await _proactiveService.onCompanionBindingChanged();
      if (!mounted) return;
      setState(() {
        _proactiveEnabled = _proactiveService.enabled;
        _proactiveTimes = _proactiveService.timesPerDay;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cardId == null
                ? '已解绑陪伴角色'
                : '已绑定「${_controller.characterCard?.name ?? ''}」',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('绑定失败: $e')));
    }
  }

  Future<void> _toggleProactive(bool value) async {
    if (_proactiveBusy) return;
    if (value && _controller.characterCard == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请先绑定一个陪伴角色')));
      return;
    }
    setState(() => _proactiveBusy = true);
    try {
      final ok = await _proactiveService.setEnabled(value);
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('请先绑定一个陪伴角色')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('主动联系设置失败: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _proactiveBusy = false;
          _proactiveEnabled = _proactiveService.enabled;
          _proactiveTimes = _proactiveService.timesPerDay;
        });
      }
    }
  }

  Future<void> _setProactiveTimes(int value) async {
    setState(() => _proactiveTimes = value.clamp(1, 5));
    try {
      await _proactiveService.setTimesPerDay(value);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('保存主动联系次数失败: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final boundCard = _controller.characterCard;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('陪伴设置'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            // 当前绑定角色
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '当前陪伴角色',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
                ),
                child: boundCard == null
                    ? const ListTile(
                        leading: Icon(Icons.person_off, color: Colors.grey),
                        title: Text('未绑定角色'),
                        subtitle: Text('从下方列表选择一个角色开始陪伴'),
                      )
                    : ListTile(
                        leading: _buildAvatar(boundCard),
                        title: Text(
                          boundCard.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          boundCard.shortDescription ?? boundCard.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: TextButton(
                          onPressed: () => _bind(null),
                          child: const Text('解绑'),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '主动联系',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildProactiveCard(boundCard),
            ),
            const SizedBox(height: 24),
            // 角色列表
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '选择角色',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ),
            const SizedBox(height: 4),
            if (_loadingCards)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_cards.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('还没有角色卡，请先到「角色卡配置」创建')),
              )
            else
              for (final card in _cards)
                ListTile(
                  leading: _buildAvatar(card),
                  title: Text(card.name),
                  subtitle:
                      card.shortDescription != null &&
                          card.shortDescription!.isNotEmpty
                      ? Text(
                          card.shortDescription!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        )
                      : null,
                  trailing: boundCard?.id == card.id
                      ? const Icon(Icons.check_circle, color: AppColors.primary)
                      : null,
                  onTap: () {
                    // 点击已绑定的角色 = 解绑
                    if (boundCard?.id == card.id) {
                      _bind(null);
                    } else {
                      _bind(card.id);
                    }
                  },
                ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: const Text(
                '提示：绑定后，陪伴页与角色聊天页共享同一段对话历史；'
                '回复后是否自动朗读跟随角色卡的「自动朗读AI回复」开关。',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProactiveCard(CharacterCard? boundCard) {
    final canToggle =
        !_proactiveBusy && (boundCard != null || _proactiveEnabled);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          SwitchListTile(
            title: const Text('每日主动联系'),
            subtitle: const Text('每天随机时间点或陪伴页挂机时，由 AI 决定是否主动找你'),
            value: _proactiveEnabled,
            onChanged: canToggle ? _toggleProactive : null,
          ),
          if (_proactiveEnabled) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
              child: Row(
                children: [
                  const Text('每天随机时间点'),
                  Expanded(
                    child: Slider(
                      value: _proactiveTimes.toDouble().clamp(1, 5),
                      min: 1,
                      max: 5,
                      divisions: 4,
                      label: '$_proactiveTimes',
                      onChanged: _proactiveBusy
                          ? null
                          : (value) =>
                                setState(() => _proactiveTimes = value.round()),
                      onChangeEnd: _proactiveBusy
                          ? null
                          : (value) => _setProactiveTimes(value.round()),
                    ),
                  ),
                  SizedBox(
                    width: 24,
                    child: Text(
                      '$_proactiveTimes',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Text(
              '可触发时间 00:00～24:00；错过的时间点会在下次启动或恢复时补发。'
              '停留在陪伴页挂机超过 5 分钟后，每随机 5～10 分钟也会触发一次空闲决策；'
              '离开陪伴页、切到后台或发送消息时重新计时；浮窗/多窗口下页面仍可见时，'
              '失焦不会中断挂机计时。'
              '角色开启工具时，AI 可以先调用搜索、天气等工具，再决定是否发送。',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
          const Divider(height: 1),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _showProactiveDebugLog,
              icon: const Icon(Icons.bug_report_outlined, size: 18),
              label: const Text('查看调试日志'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showProactiveDebugLog() async {
    final log = ProactiveDebugLog.instance;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560, maxHeight: 620),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bug_report_outlined),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          '主动联系调试日志',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: '关闭',
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const Text(
                    '最新日志在上方；最多保留最近 300 条，仅本次 App 运行有效。',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ValueListenableBuilder<int>(
                      valueListenable: log.revision,
                      builder: (context, value, child) {
                        final entries = log.entries.reversed.toList();
                        if (entries.isEmpty) {
                          return const Center(
                            child: Text('暂无日志。请保持主动联系开启并留在陪伴页等待触发。'),
                          );
                        }
                        final text = entries
                            .map((entry) => entry.formatted)
                            .join('\n');
                        return Container(
                          width: double.maxFinite,
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.all(10),
                          child: SingleChildScrollView(
                            child: SelectableText(
                              text,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.45,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => log.clear(),
                        child: const Text('清空'),
                      ),
                      const SizedBox(width: 4),
                      TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: log.dump()),
                          );
                          if (!dialogContext.mounted) return;
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                            const SnackBar(content: Text('调试日志已复制')),
                          );
                        },
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('复制全部'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAvatar(CharacterCard card) {
    final avatarPath = card.avatar;
    if (avatarPath != null &&
        avatarPath.isNotEmpty &&
        File(avatarPath).existsSync()) {
      return CircleAvatar(
        backgroundImage: FileImage(File(avatarPath)),
        radius: 22,
      );
    }
    return CircleAvatar(
      radius: 22,
      backgroundColor: AppColors.primary,
      child: const Icon(Icons.person, color: Colors.white),
    );
  }
}
