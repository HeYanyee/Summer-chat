// tts_config_page.dart
// TTS（文字转语音）配置页。
// 每个 TTS 服务（MiniMax / 豆包）一个配置块：
// - 「启用/弃用」开关（同一时间仅有一个 TTS 服务可启用，复用 isDefault 语义）
// - 模型选择下拉
// - API Key 输入（保存按钮 / 回车保存）
// - 音色下拉选择（音色列表见 utils/tts_voices.dart）
import 'package:flutter/material.dart';
import '../../models/app_settings.dart';
import '../../services/lip_sync/lip_sync_calibrator.dart';
import '../../services/lip_sync/vowel_profile.dart';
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
  final LipSyncCalibrationService _calibration = LipSyncCalibrationService();
  List<ApiConfig> _ttsConfigs = [];
  bool _isLoading = true;
  ApiConfig? _activeTtsConfig;
  VowelProfile? _calibrationProfile;
  bool _calibrationLoading = true;
  bool _calibrationBusy = false;
  String _calibrationProgress = '';
  String? _calibrationError;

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
    await _loadCalibrationState();
  }

  Future<void> _loadCalibrationState() async {
    try {
      final config = await _calibration.voiceService.refreshTtsConfig();
      final profile = config == null
          ? null
          : await _calibration.loadSavedProfile();
      if (!mounted) return;
      setState(() {
        _activeTtsConfig = config;
        _calibrationProfile = profile;
        _calibrationLoading = false;
        if (!_calibrationBusy) {
          _calibrationProgress = '';
          _calibrationError = null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _calibrationLoading = false;
        _calibrationError = '读取 TTS 配置失败：$e';
      });
    }
  }

  Future<void> _calibrateCurrentVoice() async {
    if (_calibrationBusy) return;
    setState(() {
      _calibrationBusy = true;
      _calibrationError = null;
      _calibrationProgress = '准备校准当前 TTS 音色...';
    });
    try {
      final profile = await _calibration.calibrateCurrentVoice(
        onProgress: (progress) {
          if (mounted) setState(() => _calibrationProgress = progress);
        },
      );
      if (!mounted) return;
      setState(() {
        _calibrationProfile = profile;
        _calibrationProgress = '校准完成，已缓存当前 TTS 音色的 A/I/U/E/O 模板';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _calibrationError = '校准失败：$e');
    } finally {
      if (mounted) setState(() => _calibrationBusy = false);
    }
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
      appBar: AppBar(title: const Text('TTS 配置')),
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
                  const SizedBox(height: 4),
                  _buildCalibrationCard(),
                ],
              ),
      ),
    );
  }

  Widget _buildCalibrationCard() {
    final config = _activeTtsConfig;
    final profile = _calibrationProfile;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.record_voice_over,
                  color: Theme.of(context).primaryColor,
                ),
                const SizedBox(width: 8),
                Text(
                  '元音口型校准',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_calibrationLoading)
              const Text('正在读取当前 TTS 配置...')
            else if (config == null)
              const Text(
                '还没有已启用的 TTS 服务，请先填写 API Key 并打开对应服务的启用开关。',
                style: TextStyle(color: Colors.red, fontSize: 13),
              )
            else ...[
              Text('当前音色：${config.provider} / ${config.modelName}'),
              const SizedBox(height: 2),
              Text(
                '音色：${_calibration.voiceService.effectiveVoiceIdFor(config)}',
              ),
              const SizedBox(height: 4),
              Text(
                profile == null
                    ? '当前音色尚未校准'
                    : '已缓存模板：${profile.createdAt.toLocal()}（5 个元音）',
                style: TextStyle(
                  fontSize: 12,
                  color: profile == null ? Colors.orange : Colors.green[700],
                ),
              ),
            ],
            const SizedBox(height: 8),
            const Text(
              '会调用 5 次 TTS 合成短句，为当前音色生成并缓存 A/I/U/E/O 口型模板；'
              '模板按「提供商 + 模型 + 音色」分别保存，切换音色后自动失效。',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed:
                    _calibrationBusy || _calibrationLoading || config == null
                    ? null
                    : _calibrateCurrentVoice,
                icon: const Icon(Icons.record_voice_over),
                label: Text(_calibrationBusy ? '校准中...' : '校准当前音色'),
              ),
            ),
            if (_calibrationBusy || _calibrationProgress.isNotEmpty) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(value: _calibrationBusy ? null : 1),
              const SizedBox(height: 6),
              Text(_calibrationProgress, style: const TextStyle(fontSize: 12)),
            ],
            if (_calibrationError != null) ...[
              const SizedBox(height: 8),
              Text(
                _calibrationError!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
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
    _showMessage(
      enabled ? '已启用 ${widget.def.title}' : '已弃用 ${widget.def.title}',
    );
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
              initialValue:
                  (cfg != null && widget.def.models.contains(cfg.modelName))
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
