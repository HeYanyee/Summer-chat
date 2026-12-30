import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:summer/models/tool.dart';
import 'package:summer/tools/note_tool.dart';
import 'package:summer/tools/tool_list.dart';
import '../models/chat_session.dart';
import '../models/chat_message.dart';
import '../models/app_settings.dart';
import '../models/character_card.dart';
import '../models/period.dart';
import '../models/schedule.dart';
import '../services/tos_service.dart';
import '../utils/constants.dart';
import 'package:http/http.dart' as http;
import 'package:isar_plus/isar_plus.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:async'; // 引入 Completer
import 'package:flutter/foundation.dart'; // 引入 kDebugMode

// 导入操作选项
enum ImportCharacterAction { cancel, rename, overwrite }

class ToolStorageService {
  static final ToolStorageService _instance = ToolStorageService._internal();
  factory ToolStorageService() => _instance;
  ToolStorageService._internal();

  static const String _toolsFileName = 'custom_tools.json';
  static const String _presetToolsFileName = 'preset_tools.json';
  static const String _wallpaperPathFileName = 'wallpaper_path.txt';
  static const String _companionSettingsFileName = 'companion_settings.json';

  late String _toolsFilePath;
  late String _presetToolsFilePath;
  late String _wallpaperPathFilePath;
  late String _companionSettingsFilePath;

  // 初始化文件路径
  Future<void> initialize() async {
    final dir = await getApplicationDocumentsDirectory();
    _toolsFilePath = '${dir.path}/$_toolsFileName';
    _presetToolsFilePath = '${dir.path}/$_presetToolsFileName';
    _wallpaperPathFilePath = '${dir.path}/$_wallpaperPathFileName';
    _companionSettingsFilePath = '${dir.path}/$_companionSettingsFileName';

    // 确保预设工具文件存在
    await _ensurePresetToolsFile();
  }

  /// 保存壁纸文件路径到本地（覆盖）
  Future<void> saveWallpaperPath(String filePath) async {
    try {
      final file = File(_wallpaperPathFilePath);
      await file.writeAsString(filePath);
    } catch (e) {
      debugPrint('保存壁纸路径失败: $e');
    }
  }

  /// 读取已保存的壁纸路径，如果不存在返回null
  Future<String?> loadWallpaperPath() async {
    try {
      final file = File(_wallpaperPathFilePath);
      if (!await file.exists()) return null;
      final content = await file.readAsString();
      return content.isEmpty ? null : content;
    } catch (e) {
      debugPrint('读取壁纸路径失败: $e');
      return null;
    }
  }

  /// 删除已保存的壁纸路径
  Future<void> deleteWallpaperPath() async {
    try {
      final file = File(_wallpaperPathFilePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('删除壁纸路径失败: $e');
    }
  }

  // ========== 陪伴页设置（companion_settings.json） ==========

  /// 读取陪伴设置（JSON），文件不存在或解析失败时返回空 Map
  Future<Map<String, dynamic>> loadCompanionSettings() async {
    try {
      final file = File(_companionSettingsFilePath);
      if (!await file.exists()) return {};
      final content = await file.readAsString();
      if (content.isEmpty) return {};
      return jsonDecode(content) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('读取陪伴设置失败: $e');
      return {};
    }
  }

  /// 保存陪伴设置（覆盖写入）
  Future<void> saveCompanionSettings(Map<String, dynamic> settings) async {
    try {
      final file = File(_companionSettingsFilePath);
      await file.writeAsString(jsonEncode(settings));
    } catch (e) {
      debugPrint('保存陪伴设置失败: $e');
    }
  }

  /// 读取陪伴页绑定的角色卡 id（null = 未绑定）
  Future<int?> loadCompanionCharacterId() async {
    final settings = await loadCompanionSettings();
    final v = settings['characterId'];
    return v is int ? v : null;
  }

  /// 保存陪伴页绑定的角色卡 id（传 null 表示解绑）
  Future<void> saveCompanionCharacterId(int? characterId) async {
    final settings = await loadCompanionSettings();
    if (characterId == null) {
      settings.remove('characterId');
    } else {
      settings['characterId'] = characterId;
    }
    await saveCompanionSettings(settings);
  }

  /// 读取陪伴页消息气泡区是否展开（默认展开）
  Future<bool> loadCompanionBubblesExpanded() async {
    final settings = await loadCompanionSettings();
    return settings['bubblesExpanded'] as bool? ?? true;
  }

  /// 保存陪伴页消息气泡区展开状态
  Future<void> saveCompanionBubblesExpanded(bool expanded) async {
    final settings = await loadCompanionSettings();
    settings['bubblesExpanded'] = expanded;
    await saveCompanionSettings(settings);
  }

  // 确保预设工具文件存在
  Future<void> _ensurePresetToolsFile() async {
    final file = File(_presetToolsFilePath);
    if (!await file.exists()) {
      // 创建默认预设工具
      final presetTools = PredefinedTools.getAllPredefinedTools();
      await savePresetTools(presetTools);
    }
  }

  // ========== 预设工具（只读） ==========

  /// 加载预设工具列表
  Future<List<Tool>> loadPresetTools() async {
    try {
      final file = File(_presetToolsFilePath);
      if (!await file.exists()) {
        return [];
      }
      final jsonString = await file.readAsString();
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((json) => Tool.fromJson(json)).toList();
    } catch (e) {
      debugPrint('加载预设工具失败: $e');
      return [];
    }
  }

  /// 保存预设工具（通常用于初始化）
  Future<void> savePresetTools(List<Tool> tools) async {
    try {
      final jsonList = tools.map((t) => t.toJson()).toList();
      final jsonString = jsonEncode(jsonList);
      final file = File(_presetToolsFilePath);
      await file.writeAsString(jsonString);
    } catch (e) {
      debugPrint('保存预设工具失败: $e');
    }
  }

  // ========== 自定义工具（可读写） ==========

  /// 加载所有工具（预设 + 自定义）
  Future<List<Tool>> loadAllTools() async {
    final presetTools = await loadPresetTools();
    final customTools = await loadCustomTools();
    return [...presetTools, ...customTools];
  }

  /// 加载自定义工具
  Future<List<Tool>> loadCustomTools() async {
    try {
      final file = File(_toolsFilePath);
      if (!await file.exists()) {
        return [];
      }
      final jsonString = await file.readAsString();
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((json) => Tool.fromJson(json)).toList();
    } catch (e) {
      debugPrint('加载自定义工具失败: $e');
      return [];
    }
  }

  /// 保存工具（覆盖保存）
  Future<void> saveTools(List<Tool> tools) async {
    try {
      final jsonList = tools.map((t) => t.toJson()).toList();
      final jsonString = jsonEncode(jsonList);
      final file = File(_toolsFilePath);
      await file.writeAsString(jsonString);
    } catch (e) {
      debugPrint('保存工具失败: $e');
    }
  }

  /// 添加或更新工具
  Future<void> upsertTool(Tool tool) async {
    final tools = await loadCustomTools();
    final index = tools.indexWhere((t) => t.id == tool.id);

    if (index >= 0) {
      tools[index] = tool; // 更新
    } else {
      tools.add(tool); // 添加
    }

    await saveTools(tools);
  }

  /// 删除工具
  Future<void> deleteTool(String toolId) async {
    final tools = await loadCustomTools();
    tools.removeWhere((t) => t.id == toolId);
    await saveTools(tools);
  }

  /// 根据ID获取工具
  Future<Tool?> getToolById(String toolId) async {
    final allTools = await loadAllTools();
    try {
      return allTools.firstWhere((t) => t.id == toolId);
    } catch (e) {
      return null;
    }
  }

  /// 根据名称获取工具
  Future<Tool?> getToolByName(String toolName) async {
    final allTools = await loadAllTools();
    try {
      return allTools.firstWhere((t) => t.name == toolName);
    } catch (e) {
      return null;
    }
  }

  /// 根据ID列表获取工具
  Future<List<Tool>> getToolsByIds(List<String> toolIds) async {
    final allTools = await loadAllTools();
    return allTools.where((t) => toolIds.contains(t.id)).toList();
  }

  /// 获取所有启用的工具
  Future<List<Tool>> getEnabledTools() async {
    final allTools = await loadAllTools();
    return allTools.where((t) => t.enabled).toList();
  }

  /// 重置自定义工具（清空）
  Future<void> resetCustomTools() async {
    await saveTools([]);
  }

  /// 导出工具到JSON字符串
  Future<String> exportToolsToJson() async {
    final tools = await loadCustomTools();
    return jsonEncode(tools.map((t) => t.toJson()).toList());
  }

  /// 从JSON字符串导入工具
  Future<void> importToolsFromJson(String jsonString) async {
    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      final tools = jsonList.map((json) => Tool.fromJson(json)).toList();
      await saveTools(tools);
    } catch (e) {
      throw Exception('导入工具失败: $e');
    }
  }
}

class IsarStorageService {
  static final int _settingsId = 1;
  static Isar? _isar;
  static bool _isInitializing = false;
  static Completer<Isar>? _dbCompleter;

  static Future<Isar> get database async {
    if (_isar != null && _isar!.isOpen) return _isar!;

    // 防止重复初始化
    if (_isInitializing && _dbCompleter != null) {
      return await _dbCompleter!.future;
    }

    _isInitializing = true;
    _dbCompleter = Completer<Isar>();

    try {
      _isar = await _initDb();
      _dbCompleter!.complete(_isar);
      return _isar!;
    } catch (e) {
      _dbCompleter!.completeError(e);
      throw Exception('Failed to initialize database: $e');
    } finally {
      _isInitializing = false;
    }
  }

  static Future<Isar> _initDb() async {
    final dir = await getApplicationDocumentsDirectory();
    List<IsarGeneratedSchema> schemas = [
      ChatSessionSchema,
      ChatMessageSchema,
      AppSettingsSchema,
      ApiConfigSchema,
      TosConfigSchema,
      LocationConfigSchema,
      CharacterCardSchema,
      NoteSchema,
      ScheduleSchema,
      PeriodSchema,
    ];
    debugPrint('Isar database path: ${dir.path}');
    // 在这里添加isar的实体类
    final isar = Isar.open(
      schemas: schemas,
      directory: dir.path,
      inspector: kDebugMode,
    );
    // 模型列表更新后，自动清掉设备上已不再支持的旧聊天 API 配置。
    final removed = _deleteUnsupportedChatApiConfigs(isar);
    if (removed.isNotEmpty) {
      debugPrint('已自动删除 ${removed.length} 个不再支持的聊天 API 配置: $removed');
    }
    return isar;
  }

  static Future<void> closeDatabase() async {
    if (_isar != null && _isar!.isOpen) {
      _isar!.close();
    }
    _isar = null;
    _dbCompleter = null;
  }

  // 清除所有与数据库相关的状态
  static void reset() {
    _isar = null;
    _dbCompleter = null;
  }

  /// 工具相关（代理到 ToolStorageService）
  static Future<List<Tool>> loadAllTools() async {
    final toolStorage = ToolStorageService();
    await toolStorage.initialize();
    return await toolStorage.loadAllTools();
  }

  static Future<Tool?> getTool(String toolId) async {
    final toolStorage = ToolStorageService();
    await toolStorage.initialize();
    return await toolStorage.getToolById(toolId);
  }

  static Future<Tool?> getToolByName(String toolName) async {
    final toolStorage = ToolStorageService();
    await toolStorage.initialize();
    return await toolStorage.getToolByName(toolName);
  }

  static Future<List<Tool>> getToolsByIds(List<String> toolIds) async {
    final toolStorage = ToolStorageService();
    await toolStorage.initialize();
    return await toolStorage.getToolsByIds(toolIds);
  }

  static Future<List<Tool>> getEnabledTools() async {
    final toolStorage = ToolStorageService();
    await toolStorage.initialize();
    return await toolStorage.getEnabledTools();
  }

  static Future<void> saveTool(Tool tool) async {
    final toolStorage = ToolStorageService();
    await toolStorage.initialize();
    await toolStorage.upsertTool(tool);
  }

  static Future<void> deleteTool(String toolId) async {
    final toolStorage = ToolStorageService();
    await toolStorage.initialize();
    await toolStorage.deleteTool(toolId);
  }

  static Future<List<Tool>> loadPresetTools() async {
    final toolStorage = ToolStorageService();
    await toolStorage.initialize();
    return await toolStorage.loadPresetTools();
  }

  /// 对话相关
  // 加载会话
  static Future<List<ChatSession>> loadSessions() async {
    final isar = await database;
    return isar.chatSessions.where().findAll();
  }

  // 保存会话
  static Future<void> saveSessions(List<ChatSession> sessions) async {
    final isar = await database;
    isar.write((isar) {
      for (var session in sessions) {
        if (session.id == 0) {
          session.id = isar.chatSessions.autoIncrement();
        }
      }
      isar.chatSessions.putAll(sessions);
    });
  }

  static Future<ChatSession?> getSession(int sessionId) async {
    final isar = await database;
    return isar.chatSessions.get(sessionId);
  }

  // 保存单条消息，并自动更新对应会话的lastMsgContent和lastMsgTime
  static Future<void> saveMessage(ChatMessage msg) async {
    final isar = await database;
    isar.write((isar) {
      // 消息 id 为 0 时分配新ID，避免记录互相覆盖
      if (msg.id == 0) {
        msg.id = isar.chatMessages.autoIncrement();
      }
      // 保存消息
      isar.chatMessages.put(msg);

      // 查找并更新对应会话的最近消息内容和时间
      final session = isar.chatSessions.get(msg.sessionId!);
      if (session != null) {
        session.lastMsgContent = msg.content;
        session.lastMsgTime = msg.timestamp;
        isar.chatSessions.put(session);
      }
    });
  }

  static Future<void> updateSession(ChatSession session) async {
    final isar = await database;
    isar.write((isar) {
      isar.chatSessions.put(session);
    });
  }

  static Future<void> deleteSession(int sessionId) async {
    final isar = await database;
    isar.write((isar) {
      // 先检查会话是否存在
      final exists = isar.chatSessions.get(sessionId) != null;
      if (!exists) return;

      // 删除关联消息
      isar.chatMessages.where().sessionIdEqualTo(sessionId).deleteAll();

      // 删除会话
      isar.chatSessions.delete(sessionId);
    });
  }

  /// 更新单条消息实体
  static Future<void> updateMessage(ChatMessage msg) async {
    final isar = await database;
    isar.write((isar) {
      // 消息 id 为 0 时分配新ID，避免记录互相覆盖
      if (msg.id == 0) {
        msg.id = isar.chatMessages.autoIncrement();
      }
      isar.chatMessages.put(msg);
    });
  }

  /// 删除一个消息列表
  static Future<void> deleteMessagesList(List<ChatMessage> msgs) async {
    final isar = await database;
    final ids = msgs.map((m) => m.id).whereType<int>().toList();
    if (ids.isEmpty) return;
    isar.write((isar) {
      isar.chatMessages.deleteAll(ids);
    });
  }

  static Future<void> deleteMessagesAfter(
    int sessionId,
    DateTime timestamp,
  ) async {
    final isar = await database;
    isar.write((isar) {
      // 删除指定会话中，时间戳晚于给定时间的所有消息
      final messagesToDelete = isar.chatMessages
          .where()
          .sessionIdEqualTo(sessionId)
          .timestampGreaterThan(timestamp)
          .findAll();

      // 批量删除消息
      isar.chatMessages.deleteAll(messagesToDelete.map((e) => e.id).toList());

      // 更新会话的最后消息信息
      final session = isar.chatSessions.get(sessionId);
      if (session != null) {
        final lastMsg = isar.chatMessages
            .where()
            .sessionIdEqualTo(sessionId)
            .sortByTimestampDesc()
            .findFirst();

        session.lastMsgContent = lastMsg?.content;
        session.lastMsgTime = lastMsg?.timestamp;

        isar.chatSessions.put(session);
      }
    });
  }

  static Future<List<ChatMessage>> getMessages(int sessionId) async {
    final isar = await database;
    final messages = isar.chatMessages
        .where()
        .sessionIdEqualTo(sessionId)
        .findAll();
    return messages;
  }

  // API管理
  static bool _isChatApiConfig(ApiConfig cfg) =>
      cfg.type != 'tts' && cfg.type != ApiConstants.webToolConfigType;

  /// 删除设备上已经不在当前支持列表中的聊天 API 配置（连同设置里的引用）。
  /// 只处理聊天配置：TTS 配置的 modelName 是 API 模型名，不走 defaultModels。
  static List<int> _deleteUnsupportedChatApiConfigs(Isar isar) {
    final invalidIds = isar.apiConfigs
        .where()
        .findAll()
        .where(
          (cfg) =>
              _isChatApiConfig(cfg) &&
              !ApiConfig.isSupportedChatModelName(cfg.modelName),
        )
        .map((cfg) => cfg.id)
        .toList();
    _deleteApiConfigsSync(isar, invalidIds);
    return invalidIds;
  }

  /// 同步删除若干 API 配置，并清理 AppSettings.apiProviders 中的关联 id。
  static void _deleteApiConfigsSync(Isar isar, List<int> ids) {
    if (ids.isEmpty) return;
    isar.write((isar) {
      isar.apiConfigs.deleteAll(ids);
      final settings = isar.appSettings.get(_settingsId);
      if (settings != null) {
        settings.apiProviders.removeWhere(ids.contains);
        isar.appSettings.put(settings);
      }
    });
  }

  // 读取所有API配置
  static Future<List<ApiConfig>> getApiConfigs() async {
    final isar = await database;
    // 旧的失效聊天配置直接删除，不再把它们改写成某个替代模型。
    _deleteUnsupportedChatApiConfigs(isar);
    return isar.apiConfigs.where().findAll();
  }

  // 添加API配置
  static Future<int> addApiConfig(ApiConfig config) async {
    final isar = await database;
    int newId = 0;
    isar.write((isar) {
      // 先分配新ID再保存，避免以 id=0 保存导致记录互相覆盖
      config.id = isar.apiConfigs.autoIncrement();
      newId = config.id;
      isar.apiConfigs.put(config);

      // 关联到AppSettings
      var settings = isar.appSettings.get(_settingsId);
      settings ??= AppSettings()..id = _settingsId;
      settings.apiProviders.add(newId);
      isar.appSettings.put(settings);
    });
    return newId;
  }

  // 删除API配置
  static Future<void> deleteApiConfig(int id) async {
    final isar = await database;
    isar.write((isar) {
      // 从主设置中移除关联
      final settings = isar.appSettings.get(_settingsId);
      if (settings != null) {
        settings.apiProviders.remove(id);
      }

      // 删除配置实体
      isar.apiConfigs.delete(id);
    });
  }

  static Future<void> updateApiConfig(ApiConfig config) async {
    final isar = await database;
    isar.write((isar) {
      isar.apiConfigs.put(config);
    });
  }

  // 将API配置设为默认
  static Future<void> setDefaultApiConfig(int id) async {
    final isar = await database;
    isar.write((isar) {
      // 重置所有默认状态
      final defaultConfigs = isar.apiConfigs
          .where()
          .isDefaultEqualTo(true)
          .findAll();

      for (final config in defaultConfigs) {
        config.isDefault = false;
      }

      isar.apiConfigs.putAll(defaultConfigs);

      // 设置当前为默认
      final config = isar.apiConfigs.get(id);
      if (config != null) {
        config.isDefault = true;
        isar.apiConfigs.put(config);
      }
    });
  }

  // 根据ID获取API配置
  static Future<ApiConfig?> getApiConfigById(int id) async {
    final isar = await database;
    final cfg = isar.apiConfigs.get(id);
    if (cfg == null) return null;
    if (_isChatApiConfig(cfg) &&
        !ApiConfig.isSupportedChatModelName(cfg.modelName)) {
      _deleteApiConfigsSync(isar, [id]);
      return null;
    }
    return cfg;
  }

  // 根据提供商名称获取API配置（仅聊天类型）
  static Future<ApiConfig?> getApiConfig(String modelName) async {
    // 旧模型名不再回退到“豆包1.8”；不受支持的名称不会匹配任何配置。
    if (!ApiConfig.isSupportedChatModelName(modelName)) return null;
    final isar = await database;
    final configs = isar.apiConfigs
        .where()
        .modelNameEqualTo(modelName)
        .findAll();
    for (final cfg in configs) {
      if (!_isChatApiConfig(cfg)) continue;
      if (ApiConfig.isSupportedChatModelName(cfg.modelName)) return cfg;
    }
    return null;
  }

  /// 获取 DeepSeek 网页搜索/抓取工具使用的 API 配置（与聊天/TTS 配置分开）。
  static Future<ApiConfig?> getWebToolConfig() async {
    final isar = await database;
    final configs = isar.apiConfigs.where().findAll();
    for (final cfg in configs) {
      if (cfg.type == ApiConstants.webToolConfigType) return cfg;
    }
    return null;
  }

  /// 导入和导出
  static Future<String> exportSessionMessagesToJsonText(
    int sessionId, {
    BuildContext? context, // 新增context参数用于可视化提示
  }) async {
    final isar = await database;
    // 查询该会话的所有消息，按时间排序
    final messages = isar.chatMessages
        .where()
        .sessionIdEqualTo(sessionId)
        .sortByTimestamp()
        .findAll();

    // 转为json字符串
    final jsonList = messages.map((msg) => msg.toShortJson()).toList();
    final jsonString = const JsonEncoder.withIndent('  ').convert(jsonList);
    return jsonString;
  }

  // 导出指定会话的全部消息为JSON文件，保存到指定目录（默认为软件所在目录）
  static Future<File> exportSessionMessagesToJson(
    int sessionId, {
    String? directoryPath,
    BuildContext? context, // 新增context参数用于可视化提示
  }) async {
    final isar = await database;
    // 查询该会话的所有消息，按时间排序
    final messages = isar.chatMessages
        .where()
        .sessionIdEqualTo(sessionId)
        .sortByTimestamp()
        .findAll();

    // 转为json字符串
    final jsonList = messages.map((msg) => msg.toJson()).toList();
    final jsonString = const JsonEncoder.withIndent('  ').convert(jsonList);

    // 目标目录
    String dirPath;
    if (directoryPath != null && directoryPath.isNotEmpty) {
      dirPath = directoryPath;
    } else {
      // 软件所在目录
      dirPath = Directory.current.path;
    }

    // 文件名
    final fileName = 'chat_message_$sessionId.json';
    final file = File('$dirPath${Platform.pathSeparator}$fileName');

    // 写入文件
    await file.writeAsString(jsonString);

    // 可视化提示
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('聊天文件已保存至: ${file.path}')));
    }

    return file;
  }

  // 从JSON导入聊天记录并创建新会话
  static Future<ChatSession?> _importSessionFromJson({
    required String jsonString,
    required String title,
    required BuildContext context,
  }) async {
    try {
      final List<dynamic> messagesJson = jsonDecode(jsonString);
      final isar = await IsarStorageService.database;

      // 创建新会话
      final newSession = ChatSession(
        id: isar.chatSessions.autoIncrement(),
        title: title,
      );
      isar.write((isar) {
        isar.chatSessions.put(newSession);
      });

      // 导入消息
      for (final msgJson in messagesJson) {
        final message = ChatMessage.fromJson(msgJson);
        message.sessionId = newSession.id; // 关联到新会话

        isar.write((isar) {
          message.id = isar.chatMessages.autoIncrement(); // 分配新ID，避免 id=0 覆盖
          isar.chatMessages.put(message);
          newSession.messages.add(message.id);
        });
      }

      // 更新会话的最后消息信息
      if (messagesJson.isNotEmpty) {
        final lastMsg = messagesJson.last;
        newSession.lastMsgContent = lastMsg['content'];
        newSession.lastMsgTime = DateTime.parse(lastMsg['timestamp']);

        isar.write((isar) {
          isar.chatSessions.put(newSession);
        });
      }

      return newSession;
    } catch (e) {
      if (!context.mounted) return null;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('导入失败: $e')));
      return null;
    }
  }

  static Future<void> importSessionFromJson({
    required BuildContext context,
    required Function(ChatSession) onSessionImported,
  }) async {
    try {
      // 选择文件
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.isEmpty) return;

      // 读取文件内容
      final file = File(result.files.single.path!);
      final jsonString = await file.readAsString();
      if (!context.mounted) return;

      // 让用户输入会话标题
      final controller = TextEditingController();

      final title = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('输入会话标题'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: '例如: 导入的对话'),
            onSubmitted: (value) => Navigator.pop(context, value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, controller.text);
              },
              child: const Text('确定'),
            ),
          ],
        ),
      );

      if (title == null || title.isEmpty) return;
      if (!context.mounted) return;

      // 导入会话
      final newSession = await _importSessionFromJson(
        jsonString: jsonString,
        title: title,
        context: context,
      );

      if (newSession != null) {
        onSessionImported(newSession);
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('导入成功!')));
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('导入失败: $e')));
    }
  }

  // 导出指定角色卡为JSON文件，保存到指定目录（默认为软件所在目录）
  static Future<File> exportCharacterToJson(
    String character, {
    String? directoryPath,
    BuildContext? context, // 新增context参数用于可视化提示
  }) async {
    final card = await IsarStorageService.searchCharacterCard(character);
    if (card == null) {
      throw Exception('角色卡不存在');
    }
    final jsonList = card.toJson();
    final jsonString = const JsonEncoder.withIndent('  ').convert(jsonList);

    // 目标目录
    String dirPath;
    if (directoryPath != null && directoryPath.isNotEmpty) {
      dirPath = directoryPath;
    } else {
      // 软件所在目录
      dirPath = Directory.current.path;
    }

    // 文件名
    final fileName = 'character_$character.json';
    final file = File('$dirPath${Platform.pathSeparator}$fileName');

    // 写入文件
    await file.writeAsString(jsonString);

    // 可视化提示
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('角色卡已保存至: ${file.path}')));
    }

    return file;
  }

  // 从JSON导入角色卡
  static Future<CharacterCard?> _importCharacterFromJson({
    required String jsonString,
    required BuildContext context,
  }) async {
    try {
      final Map<String, dynamic> jsonData = jsonDecode(jsonString);
      final characterCard = CharacterCard.fromJson(jsonData);
      final isar = await IsarStorageService.database;
      characterCard.id = isar.characterCards.autoIncrement(); // 设置新ID

      // 检查角色名称是否已存在
      final bool nameExists = await IsarStorageService.isCharacterNameExists(
        characterCard.name,
      );

      if (nameExists) {
        if (!context.mounted) return null;
        // 询问用户如何处理重名问题
        final result = await showDialog<ImportCharacterAction>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('角色名称冲突: ${characterCard.name}'),
            content: const Text('已存在同名的角色卡，您想要如何操作？'),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, ImportCharacterAction.cancel),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, ImportCharacterAction.rename),
                child: const Text('重命名'),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, ImportCharacterAction.overwrite),
                child: const Text('覆盖'),
              ),
            ],
          ),
        );

        switch (result) {
          case ImportCharacterAction.overwrite:
            // 查找并删除同名角色卡
            final existingCard = await IsarStorageService.searchCharacterCard(
              characterCard.name,
            );
            await IsarStorageService.deleteCharacterCard(existingCard!.id);
            break;

          case ImportCharacterAction.rename:
            if (!context.mounted) return null;
            final newName = await _showRenameDialog(
              context,
              characterCard.name,
            );
            if (newName == null || newName.isEmpty) return null;
            characterCard.name = newName;
            break;

          case ImportCharacterAction.cancel:
          default:
            return null;
        }
      }
      // 保存角色卡
      await IsarStorageService.saveCharacterCard(characterCard);
      return characterCard;
    } catch (e) {
      if (!context.mounted) return null;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('导入失败: $e')));
      return null;
    }
  }

  static Future<void> importCharacterFromJson({
    required BuildContext context,
    required Function(CharacterCard) onCardImported,
  }) async {
    try {
      // 选择文件
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.isEmpty) return;

      // 读取文件内容
      final file = File(result.files.single.path!);
      final jsonString = await file.readAsString();
      if (!context.mounted) return;

      // 导入角色卡
      final newCard = await _importCharacterFromJson(
        jsonString: jsonString,
        context: context,
      );

      if (newCard != null) {
        onCardImported(newCard);
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('"${newCard.name}"导入成功!')));
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('导入失败: $e')));
    }
  }

  // 覆盖指定会话的所有消息
  static Future<void> replaceSessionMessages(
    int sessionId,
    List<ChatMessage> newMessages,
  ) async {
    final isar = await database;
    isar.write((isar) {
      // 删除原有消息
      isar.chatMessages.where().sessionIdEqualTo(sessionId).deleteAll();

      // 插入新消息
      for (final msg in newMessages) {
        msg.id = isar.chatMessages.autoIncrement(); // 设置新ID
        msg.sessionId = sessionId;
        isar.chatMessages.put(msg);
      }

      // 更新会话最后一条消息内容和时间
      if (newMessages.isNotEmpty) {
        final session = isar.chatSessions.get(sessionId);
        if (session != null) {
          session.lastMsgContent = newMessages.last.content;
          session.lastMsgTime = newMessages.last.timestamp;
          isar.chatSessions.put(session);
        }
      }
    });
  }

  // 辅助函数：显示重命名对话框
  static Future<String?> _showRenameDialog(
    BuildContext context,
    String originalName,
  ) async {
    final controller = TextEditingController(text: originalName);

    return await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('重命名角色'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: '输入新名称'),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context, controller.text);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  // 导出角色卡所有信息并上传至云端
  static Future<void> uploadFullCharacter(
    String character, {
    BuildContext? context, // 新增context参数用于可视化提示
  }) async {
    final card = await IsarStorageService.searchCharacterCard(character);
    if (card == null) {
      throw Exception('角色卡不存在');
    }

    // 获取临时目录
    final tempDir = await getTemporaryDirectory();
    final tempPath = tempDir.path;

    // 1. 保存card为json
    final cardJson = const JsonEncoder.withIndent('  ').convert(card.toJson());
    final cardFile = File('$tempPath/character_$character.json');
    await cardFile.writeAsString(cardJson);

    // 2. 保存session为json
    final session = await getSession(card.session);
    if (session == null) {
      throw Exception('角色卡未关联会话');
    }
    final sessionJson = const JsonEncoder.withIndent(
      '  ',
    ).convert(session.toJson());
    final sessionFile = File('$tempPath/session_$character.json');
    await sessionFile.writeAsString(sessionJson);

    // 3. 保存该session下所有消息为json
    final isar = await database;
    final messages = isar.chatMessages
        .where()
        .sessionIdEqualTo(session.id)
        .sortByTimestamp()
        .findAll();
    final messagesJson = const JsonEncoder.withIndent(
      '  ',
    ).convert(messages.map((m) => m.toJson()).toList());
    final messagesFile = File('$tempPath/messages_$character.json');
    await messagesFile.writeAsString(messagesJson);

    // 4. 上传全部json文件到tos
    await TosService.uploadFile(
      cardFile.path,
      'character/character_$character.json',
    );
    await TosService.uploadFile(
      sessionFile.path,
      'character/session_$character.json',
    );
    await TosService.uploadFile(
      messagesFile.path,
      'character/messages_$character.json',
    );

    // 可视化提示
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('角色卡已上传')));
    }
  }

  // 从云端加载角色
  static Future<void> downloadFullCharacter(
    String character, {
    BuildContext? context, // context参数用于可视化提示
  }) async {
    try {
      // 生成云端文件URL
      final cardUrl = await TosService.generateUrl(
        'character/character_$character.json',
      );
      final sessionUrl = await TosService.generateUrl(
        'character/session_$character.json',
      );
      final messagesUrl = await TosService.generateUrl(
        'character/messages_$character.json',
      );

      // 下载文件
      final cardResponse = await http.get(Uri.parse(cardUrl));
      final sessionResponse = await http.get(Uri.parse(sessionUrl));
      final messagesResponse = await http.get(Uri.parse(messagesUrl));

      // 检查文件是否存在
      if (cardResponse.statusCode != 200) throw Exception('角色卡文件不存在');
      if (sessionResponse.statusCode != 200) throw Exception('会话文件不存在');
      if (messagesResponse.statusCode != 200) throw Exception('消息文件不存在');

      // 解析JSON数据
      final cardJson = jsonDecode(cardResponse.body);
      final sessionJson = jsonDecode(sessionResponse.body);
      final messagesJson = jsonDecode(messagesResponse.body) as List<dynamic>;

      // 转换数据模型
      final newCard = CharacterCard.fromJson(cardJson);
      final newSession = ChatSession.fromJson(sessionJson);
      final newMessages = messagesJson
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList();

      // 更新角色信息
      final isar = await database;
      isar.write((isar) {
        // 事务内必须使用同步查询（writeAsync 回调不支持 await）
        final currentCard = isar.characterCards
            .where()
            .nameContains(character, caseSensitive: false)
            .findFirst();
        if (currentCard != null) {
          newCard.id = currentCard.id;
        }
        isar.characterCards.put(newCard);
        // 更新 session 信息
        newSession.id = isar.chatSessions.autoIncrement(); // 设置新ID
        newCard.session = newSession.id;
        final sessionId = newCard.session;

        // 更新 message 信息
        isar.chatMessages.where().sessionIdEqualTo(sessionId).deleteAll();
        for (final msg in newMessages) {
          msg.id = isar.chatMessages.autoIncrement(); // 设置新ID
          msg.sessionId = sessionId;
          isar.chatMessages.put(msg);
        }

        // 更新会话最后消息
        if (newMessages.isNotEmpty) {
          newSession.lastMsgContent = newMessages.last.content;
          newSession.lastMsgTime = newMessages.last.timestamp;
        }

        isar.characterCards.put(newCard);
        isar.chatSessions.put(newSession);
      });
      // 可视化提示
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$character 角色卡已加载')));
      }
    } catch (e) {
      // 错误处理
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('加载失败: ${e.toString()}')));
      }
    }
  }

  // ==================== 笔记云端同步 ====================

  /// 清洗文件名中的非法字符（Windows 文件系统 / 云对象key 通用）
  static String _sanitizeFileName(String name) {
    return name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  }

  /// 导出所有笔记为独立 JSON 文件并上传至云端 notes/ 文件夹
  /// 每个笔记对应一个文件，文件名为笔记名
  static Future<void> uploadNotesToCloud({BuildContext? context}) async {
    final notes = await getAllNotes();
    if (notes.isEmpty) {
      throw Exception('没有笔记可上传');
    }

    final tempDir = await getTemporaryDirectory();
    int uploaded = 0;
    for (final note in notes) {
      // 1. 保存笔记为json到临时目录
      final noteJson = const JsonEncoder.withIndent(
        '  ',
      ).convert(note.toJson());
      final safeName = _sanitizeFileName(note.name);
      final tempFile = File('${tempDir.path}/$safeName.json');
      await tempFile.writeAsString(noteJson);

      // 2. 上传到云端 notes/ 文件夹，文件名为笔记名
      await TosService.uploadFile(tempFile.path, 'notes/$safeName.json');
      uploaded++;
    }

    // 可视化提示
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('已上传 $uploaded 个笔记到云端')));
    }
  }

  /// 从云端 notes/ 文件夹下载全部笔记
  /// 本地已存在同名笔记时以云端版本覆盖，否则新建
  static Future<void> downloadNotesFromCloud({BuildContext? context}) async {
    // 1. 列出云端 notes/ 文件夹下的所有文件
    final keys = await TosService.listFiles('notes/');
    if (keys.isEmpty) {
      throw Exception('云端没有笔记');
    }

    int imported = 0;
    int failed = 0;
    for (final key in keys) {
      try {
        // 2. 生成预签名URL并下载
        final url = await TosService.generateUrl(key);
        final response = await http.get(Uri.parse(url));
        if (response.statusCode != 200) {
          failed++;
          continue;
        }

        // 3. 解析JSON（使用UTF-8解码，避免中文乱码）
        final json = jsonDecode(utf8.decode(response.bodyBytes));
        final note = Note.fromJson(json as Map<String, dynamic>);

        // 4. 同名覆盖本地，否则新建（忽略云端id，本地重新分配）
        final existing = await getNoteByName(note.name);
        note.id = existing != null ? existing.id : 0;
        await saveNote(note);
        imported++;
      } catch (e) {
        failed++;
      }
    }

    // 可视化提示
    if (context != null && context.mounted) {
      final msg = failed > 0
          ? '下载完成：导入 $imported 个笔记，$failed 个失败'
          : '已下载 $imported 个笔记';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  // TOS管理
  // 读取TosConfig（返回第一个配置，或null）
  static Future<TosConfig?> getTosConfig() async {
    final isar = await database;
    return isar.tosConfigs.where().findFirst();
  }

  // 保存或更新TosConfig（如已存在则更新，否则新建）
  static Future<void> saveTosConfig(TosConfig config) async {
    final isar = await database;
    isar.write((isar) {
      // 检查是否已有TosConfig
      final existing = isar.tosConfigs.where().findFirst();
      if (existing != null) {
        existing.ak = config.ak;
        existing.sk = config.sk;
        existing.bucket = config.bucket;
        isar.tosConfigs.put(existing);
      } else {
        config.id = isar.tosConfigs.autoIncrement(); // 设置新ID
        isar.tosConfigs.put(config);
      }
    });
  }

  // 删除TosConfig
  static Future<void> deleteTosConfig() async {
    final isar = await database;
    isar.write((isar) {
      final existing = isar.tosConfigs.where().findFirst();
      if (existing != null) {
        isar.tosConfigs.delete(existing.id);
      }
    });
  }

  /// 地图api管理
  static Future<LocationConfig?> getLocationConfig() async {
    final isar = await database;
    return isar.locationConfigs.where().findFirst();
  }

  static Future<void> saveLocationConfig(LocationConfig config) async {
    final isar = await database;
    isar.write((isar) {
      // 检查是否已有LocationConfig
      final existing = isar.locationConfigs.where().findFirst();
      if (existing != null) {
        existing.key = config.key;
        isar.locationConfigs.put(existing);
      } else {
        config.id = isar.locationConfigs.autoIncrement(); // 设置新ID
        isar.locationConfigs.put(config);
      }
    });
  }

  static Future<void> deleteLocationConfig() async {
    final isar = await database;
    isar.write((isar) {
      final existing = isar.locationConfigs.where().findFirst();
      if (existing != null) {
        isar.locationConfigs.delete(existing.id);
      }
    });
  }

  /// 角色管理
  // 获取所有角色卡
  static Future<List<CharacterCard>> getAllCharacterCards() async {
    final isar = await database;
    final cards = isar.characterCards.where().findAll();
    // 预加载每个角色卡的 session 属性
    // for (final card in cards) {
    //   await card.session.load();
    // }
    return cards;
  }

  // 按ID获取角色卡
  static Future<CharacterCard?> getCharacterCardById(int id) async {
    final isar = await database;
    final card = isar.characterCards.get(id);
    // if(card!=null)  {card.session.load();}
    return card;
  }

  // 获取角色头像
  static Future<String?> getCharacterAvatarById(int characterCardId) async {
    final isar = await database;
    final card = isar.characterCards.get(characterCardId);
    return card?.avatar;
  }

  // 删除角色卡
  static Future<void> deleteCharacterCard(int id) async {
    final isar = await database;
    isar.write((isar) {
      // 先检查会话是否存在
      final card = isar.characterCards.get(id);
      if (card == null) return;
      final session = isar.chatSessions.get(card.session);
      // 删除关联消息
      if (session != null) {
        isar.chatMessages.where().sessionIdEqualTo(session.id).deleteAll();
        isar.chatSessions.delete(session.id);
      }
      isar.characterCards.delete(id);
    });
  }

  // 搜索角色卡（按名称）
  static Future<CharacterCard?> searchCharacterCard(String keyword) async {
    final isar = await database;
    final card = isar.characterCards
        .where()
        .nameContains(keyword, caseSensitive: false)
        .findFirst();
    // if(card!=null)  {await card.session.load();}
    return card;
  }

  // 检查角色名称是否已存在
  static Future<bool> isCharacterNameExists(
    String name, {
    int? excludeId,
  }) async {
    final isar = await database;
    final query = isar.characterCards.where().nameEqualTo(name);

    final existing = query.findAll();

    if (excludeId != null) {
      return existing.any((card) => card.id != excludeId);
    }
    return existing.isNotEmpty;
  }

  static Future<void> saveCharacterCard(CharacterCard card) async {
    final isar = await database;
    isar.write((isar) {
      // 检查角色名唯一性（事务内使用同步查询，不支持 await）
      final existingCards = isar.characterCards
          .where()
          .nameEqualTo(card.name)
          .findAll();
      final nameTaken = existingCards.any((c) => c.id != card.id);
      if (nameTaken) {
        throw Exception('角色名称已存在');
      }

      // 检查是否新建卡片
      final isNewCard = card.session == 0;

      if (isNewCard) {
        // 创建新会话
        ChatSession session = ChatSession(
          id: isar.chatSessions.autoIncrement(),
          title: card.name,
          character: card.name,
          systemPrompt: '',
          isCharacterSession: true,
        );
        isar.chatSessions.put(session);
        card.id = isar.characterCards.autoIncrement();
        card.session = session.id;
      }
      // 保存/更新角色卡
      isar.characterCards.put(card);
    });
  }

  /// AI笔记管理
  static Future<List<Note>> getAllNotes() async {
    final isar = await database;
    final allNote = isar.notes.where().findAll();
    return allNote;
  }

  static Future<Note?> getNote(int id) async {
    final isar = await database;
    final note = isar.notes.get(id);
    return note;
  }

  static Future<void> deleteNote(int id) async {
    final isar = await database;
    isar.write((isar) {
      final note = isar.notes.get(id);
      if (note == null) return;
      isar.notes.delete(id);
    });
  }

  static Future<Note?> getNoteByName(String name) async {
    final isar = await database;
    final note = isar.notes
        .where()
        .nameEqualTo(name, caseSensitive: false)
        .findFirst();
    return note;
  }

  static Future<bool> isNoteNameExists(String name, {int? excludeId}) async {
    final isar = await database;
    final query = isar.notes.where().nameEqualTo(name);

    final existing = query.findAll();

    if (excludeId != null) {
      return existing.any((note) => note.id != excludeId);
    }
    return existing.isNotEmpty;
  }

  static Future<void> saveNote(Note note) async {
    final isar = await database;
    isar.write((isar) {
      // // 1. 检查笔记名唯一性
      // if (await isNoteNameExists(note.name, excludeId: note.id)) {
      //   throw Exception('笔记名称已存在');
      // }
      if (note.id == 0) {
        note.id = isar.notes.autoIncrement();
      }
      // 2. 保存/更新笔记
      isar.notes.put(note);
    });
  }

  /// 日程管理
  static Future<List<Schedule>> getAllSchedules() async {
    final isar = await database;
    final schedules = isar.schedules.where().findAll();
    schedules.sort((a, b) => a.startTime.compareTo(b.startTime));
    return schedules;
  }

  static Future<Schedule?> getSchedule(int id) async {
    final isar = await database;
    return isar.schedules.get(id);
  }

  static Future<void> saveSchedule(Schedule schedule) async {
    final isar = await database;
    final now = DateTime.now();
    isar.write((isar) {
      if (schedule.id == 0) {
        schedule.id = isar.schedules.autoIncrement();
      }
      schedule.updatedAt = now;
      schedule.createdAt ??= now;
      isar.schedules.put(schedule);
    });
  }

  static Future<void> deleteSchedule(int id) async {
    final isar = await database;
    isar.write((isar) {
      isar.schedules.delete(id);
    });
  }

  /// 经期管理（按自然日记录，起止日期均包含在内）
  static Future<List<Period>> getAllPeriods() async {
    final isar = await database;
    final periods = isar.periods.where().findAll();
    periods.sort((a, b) => a.startDate.compareTo(b.startDate));
    return periods;
  }

  static Future<Period?> getPeriod(int id) async {
    final isar = await database;
    return isar.periods.get(id);
  }

  static Future<void> savePeriod(Period period) async {
    final isar = await database;
    final now = DateTime.now();
    final start = DateTime(
      period.startDate.year,
      period.startDate.month,
      period.startDate.day,
    );
    final end = DateTime(
      period.endDate.year,
      period.endDate.month,
      period.endDate.day,
    );
    isar.write((isar) {
      if (period.id == 0) {
        period.id = isar.periods.autoIncrement();
      }
      period.startDate = start;
      period.endDate = end;
      period.createdAt ??= now;
      period.updatedAt = now;
      isar.periods.put(period);
    });
  }

  static Future<void> deletePeriod(int id) async {
    final isar = await database;
    isar.write((isar) {
      isar.periods.delete(id);
    });
  }
}
