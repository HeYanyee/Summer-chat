import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../models/character_card.dart';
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

  @override
  void initState() {
    super.initState();
    _controller = Get.find<CompanionController>();
    _controller.addListener(_onControllerChanged);
    _loadCards();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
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
    super.dispose();
  }

  Future<void> _bind(int? cardId) async {
    try {
      await _controller.setCharacter(cardId);
      if (!mounted) return;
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('绑定失败: $e')),
      );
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
                  border: Border.all(
                    color: Colors.grey.withValues(alpha: 0.3),
                  ),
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
                          boundCard.shortDescription ??
                              boundCard.description,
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
                  subtitle: card.shortDescription != null &&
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
