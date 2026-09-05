// tts_config_page.dart
// TTS（文字转语音）配置页。
// 每个 TTS 服务（MiniMax / 豆包）一个配置块：
// - 「启用/弃用」开关（同一时间仅有一个 TTS 服务可启用，复用 isDefault 语义）
// - 模型选择下拉
// - API Key 输入（保存按钮 / 回车保存）
// - 音色下拉选择（音色列表见 utils/tts_voices.dart）
import 'package:flutter/material.dart';
import '../../models/app_settings.dart';
import '../../services/storage_service.dart';
import '../../utils/tts_voices.dart';

/// 一个 TTS 服务提供商的配置块描述
class _TtsProviderDef {
  final String title; // 服务标题
  final List<String> models; // 可选模型（API 模型名）
  final List<TtsVoice> voices; // 可选音色列表

  const _TtsProviderDef({
    required this.title,
    required this.models,
    required this.voices,
  });
}

const List<_TtsProviderDef> _providers = [
  _TtsProviderDef(
    title: 'MiniMax TTS 服务',
    models: [
      'speech-2.8-hd',
      'speech-2.8-turbo',
      'speech-2.6-hd',
      'speech-2.6-turbo',
      'speech-02-hd',
      'speech-02-turbo',
    ],
    voices: minimaxChineseVoices,
  ),
  _TtsProviderDef(
    title: '豆包 TTS 服务',
    models: ['seed-tts-2.0'],
    voices: doubaoChineseVoices,
  ),
];

class TtsConfigPage extends StatefulWidget {
  const TtsConfigPage({super.key});

  @override
  State<TtsConfigPage> createState() => _TtsConfigPageState();
}

class _TtsConfigPageState extends State<TtsConfigPage> {
  List<ApiConfig> _ttsConfigs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadConfigs();
  }

  Future<void> _loadConfigs() async {
    setState(() => _isLoading = true);
    final configs = await IsarStorageService.getApiConfigs();
    if (!mounted) return;
    setState(() {
      _ttsConfigs = configs.where((c) => c.type == 'tts').toList();
      _isLoading = false;
    });
  }

  /// 查找指定 provider 的配置（modelName 属于该 provider 的模型列表）
  ApiConfig? _configFor(_TtsProviderDef def) {
    for (final c in _ttsConfigs) {
      if (def.models.contains(c.modelName)) return c;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('TTS 配置'),
      ),
      // SafeArea：避免底部内容与系统导航栏/手势条重叠
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  for (final p in _providers)
                    _TtsProviderCard(
                      key: ValueKey('provider_${p.title}'),
                      def: p,
                      config: _configFor(p),
                      onChanged: _loadConfigs,
                    ),
                ],
              ),
      ),
    );
  }
}

/// 单个 TTS 服务配置卡片（StatefulWidget 持有输入框 controller，
/// 避免页面刷新时清空正在输入的 API Key）
class _TtsProviderCard extends StatefulWidget {
  final _TtsProviderDef def;
  final ApiConfig? config;
  final VoidCallback onChanged; // 数据变化后通知父级重新加载

  const _TtsProviderCard({
    super.key,
    required this.def,
    required this.config,
    required this.onChanged,
  });

  @override
  State<_TtsProviderCard> createState() => _TtsProviderCardState();
}

class _TtsProviderCardState extends State<_TtsProviderCard> {
  late final TextEditingController _keyController;

  @override
  void initState() {
    super.initState();
    _keyController = TextEditingController(text: widget.config?.apiKey ?? '');
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 1)),
    );
  }

  /// 确保配置存在（不存在则创建）
  Future<ApiConfig> _ensureConfig() async {
    final existing = widget.config;
    if (existing != null) return existing;

    final cfg = ApiConfig(modelName: widget.def.models.first)..type = 'tts';
    await IsarStorageService.addApiConfig(cfg);
    widget.onChanged();
    return cfg;
  }

  /// 启用/弃用切换（同一时间仅一个 TTS 服务可启用）
  Future<void> _toggleEnabled(bool enabled) async {
    if (!enabled && widget.config == null) return;
    if (widget.config == null) {
      // 未配置时启用：先创建再设为默认
      final cfg = await _ensureConfig();
      await IsarStorageService.setDefaultApiConfig(cfg.id);
    } else if (enabled) {
      await IsarStorageService.setDefaultApiConfig(widget.config!.id);
    } else {
      final cfg = widget.config!..isDefault = false;
      await IsarStorageService.updateApiConfig(cfg);
    }
    widget.onChanged();
    _showMessage(enabled ? '已启用 ${widget.def.title}' : '已弃用 ${widget.def.title}');
  }

  /// 保存 API Key
  Future<void> _saveKey() async {
    final cfg = await _ensureConfig();
    cfg.apiKey = _keyController.text.trim();
    await IsarStorageService.updateApiConfig(cfg);
    widget.onChanged();
    _showMessage('${widget.def.title} API Key 已保存');
  }

  /// 模型选择
  Future<void> _onModelChanged(String? modelName) async {
    if (modelName == null) return;
    final cfg = await _ensureConfig();
    cfg.modelName = modelName;
    await IsarStorageService.updateApiConfig(cfg);
    widget.onChanged();
    _showMessage('${widget.def.title} 模型已更新');
  }

  /// 音色选择
  Future<void> _onVoiceChanged(String? voiceId) async {
    if (voiceId == null) return;
    final cfg = await _ensureConfig();
    cfg.voiceId = voiceId;
    await IsarStorageService.updateApiConfig(cfg);
    widget.onChanged();
    _showMessage('${widget.def.title} 音色已更新');
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题（主题色）+ 启用/弃用按钮
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.def.title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
                Switch(
                  value: cfg?.isDefault ?? false,
                  onChanged: _toggleEnabled,
                ),
              ],
            ),
            const SizedBox(height: 4),
            // 备注：同一时间仅一个 TTS 服务可启用
            const Text(
              '同一时间仅有一个 TTS 服务可启用',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            // 模型选择
            DropdownButtonFormField<String>(
              initialValue: (cfg != null && widget.def.models.contains(cfg.modelName))
                  ? cfg.modelName
                  : null,
              decoration: const InputDecoration(
                labelText: '模型选择',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final m in widget.def.models)
                  DropdownMenuItem(value: m, child: Text(m)),
              ],
              onChanged: _onModelChanged,
            ),
            const SizedBox(height: 12),
            // API Key（State 持有 controller；回车或点保存按钮才保存）
            TextField(
              controller: _keyController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'API Key',
                border: const OutlineInputBorder(),
                hintText: '请输入 API Key',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.save_outlined),
                  tooltip: '保存 API Key',
                  onPressed: _saveKey,
                ),
              ),
              onSubmitted: (_) => _saveKey(),
            ),
            const SizedBox(height: 12),
            // 音色选择
            DropdownButtonFormField<String>(
              initialValue: cfg?.voiceId,
              decoration: const InputDecoration(
                labelText: '音色选择',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final v in widget.def.voices)
                  DropdownMenuItem(value: v.id, child: Text(v.name)),
              ],
              onChanged: _onVoiceChanged,
            ),
          ],
        ),
      ),
    );
  }
}
