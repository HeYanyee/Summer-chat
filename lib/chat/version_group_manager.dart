import 'package:isar_plus/isar_plus.dart';
import 'package:summer/models/chat_message.dart';
import 'package:summer/services/storage_service.dart';

class VersionGroupManager {
  final int sessionId;
  final List<ChatMessage> messages;
  
  VersionGroupManager({
    required this.sessionId,
    required this.messages,
  });
  
  /// 将版本组内所有消息标记为非选中
  ///
  /// 直接从数据库查询组内消息并更新，避免依赖可能过期的内存列表引用
  /// （`_messages` 被重新赋值后，缓存的列表会与最新数据脱节）
  Future<void> markVersionUnchosen(String groupId) async {
    final isar = await IsarStorageService.database;
    final groupMessages = isar.chatMessages
        .where()
        .findAll()
        .where((m) => m.versionGroup == groupId)
        .toList();
    for (final msg in groupMessages) {
      msg.isChosen = false;
      isar.write((isar) {
        isar.chatMessages.put(msg);
      });
      // 同步更新内存列表（按 id 匹配）
      for (final memMsg in messages) {
        if (memMsg.id == msg.id) {
          memMsg.isChosen = false;
        }
      }
    }
  }
  /// 创建新的版本组ID
  String createGroupId() {
    return '${sessionId}_${DateTime.now().millisecondsSinceEpoch}';
  }
  
  /// 选择版本
  Future<void> chooseVersion(ChatMessage targetMessage) async {
    final groupId = targetMessage.versionGroup;
    if (groupId == null) return;
    
    final isar = await IsarStorageService.database;
    final groupMessages = isar.chatMessages
        .where()
        .findAll()
        .where((m) => m.versionGroup == groupId)
        .toList();
    for (final msg in groupMessages) {
      msg.isChosen = (msg.id == targetMessage.id);
      isar.write((isar) {
        isar.chatMessages.put(msg);
      });
      // 同步内存
      for (final memMsg in messages) {
        if (memMsg.id == msg.id) {
          memMsg.isChosen = (memMsg.id == targetMessage.id);
        }
      }
    }
  }
  
  /// 清理未使用的版本
  Future<List<ChatMessage>> cleanupUnusedVersions() async {
    if (messages.isEmpty) return [];
    
    ChatMessage? lastAi;
    try {
      lastAi = messages.lastWhere(
        (m) => m.role == 'assistant' && m.versionGroup != null
      );
    } catch (_) {
      return [];
    }
    
    if (lastAi.versionGroup == null) return [];
    
    final isar = await IsarStorageService.database;
    final groupMessages = isar.chatMessages
        .where()
        .findAll()
        .where((m) => m.versionGroup == lastAi!.versionGroup)
        .toList();
    final toRemove = groupMessages.where((m) => !m.isChosen).toList();
    
    if (toRemove.isNotEmpty) {
      await IsarStorageService.deleteMessagesList(toRemove);
    }
    
    return toRemove;
  }
  
  /// 为消息创建新版本
  ChatMessage createNewVersion({
    required ChatMessage originalMessage,
    required String content,
    int versionOrder = 0,
  }) {
    return ChatMessage(0)
      ..id = DateTime.now().millisecondsSinceEpoch
      ..sessionId = sessionId
      ..role = originalMessage.role
      ..content = content
      ..timestamp = DateTime.now()
      ..versionGroup = originalMessage.versionGroup ?? createGroupId()
      ..versionOrder = versionOrder
      ..isChosen = true;
  }
}
