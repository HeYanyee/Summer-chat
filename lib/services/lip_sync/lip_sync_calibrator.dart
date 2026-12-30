import '../../models/app_settings.dart';
import '../voice_service.dart';
import 'mfcc_analyzer.dart';
import 'vowel_profile.dart';

class LipSyncCalibrationException implements Exception {
  final String message;

  const LipSyncCalibrationException(this.message);

  @override
  String toString() => message;
}

class ExtractedVowelTemplate {
  final List<double> template;
  final int activeFrameCount;
  final int usedFrameCount;

  const ExtractedVowelTemplate({
    required this.template,
    required this.activeFrameCount,
    required this.usedFrameCount,
  });
}

/// 从一段持续元音 PCM 中提取稳定的 MFCC 模板。
class VowelTemplateExtractor {
  final MfccConfig config;
  final MfccAnalyzer analyzer;

  VowelTemplateExtractor([this.config = MfccConfig.sr16k])
    : analyzer = MfccAnalyzer(config);

  ExtractedVowelTemplate extract(List<double> samples) {
    final frames = analyzer.analyze(samples);
    if (frames.isEmpty) {
      throw const LipSyncCalibrationException('合成音频太短，无法提取 MFCC 特征');
    }

    var maxRms = 0.0;
    for (final frame in frames) {
      if (frame.rms > maxRms) maxRms = frame.rms;
    }
    if (maxRms < 0.003) {
      throw const LipSyncCalibrationException('合成音频几乎是静音，无法校准');
    }

    // 只保留发声较充分的帧，并丢掉开头/结尾的起音、收音过渡段。
    final threshold = maxRms * 0.25;
    final active = frames.where((frame) => frame.rms >= threshold).toList();
    if (active.length < 4) {
      throw const LipSyncCalibrationException('有效发声帧太少，无法校准');
    }

    var selected = active;
    if (active.length >= 8) {
      final trimStart = (active.length * 0.15).floor();
      final trimEnd = (active.length * 0.85).ceil();
      selected = active.sublist(trimStart, trimEnd);
    }

    final template = List<double>.filled(config.mfccCount, 0);
    for (final frame in selected) {
      for (var i = 0; i < config.mfccCount; i++) {
        template[i] += frame.coefficients[i];
      }
    }
    for (var i = 0; i < config.mfccCount; i++) {
      template[i] /= selected.length;
    }

    return ExtractedVowelTemplate(
      template: template,
      activeFrameCount: active.length,
      usedFrameCount: selected.length,
    );
  }
}

/// TTS 元音自动校准。
///
/// 当前只做离线分析，不改变正常的 MP3 朗读/播放流程。
class LipSyncCalibrationService {
  final VoiceService voiceService;
  final VowelProfileStore store;
  final MfccConfig mfccConfig;
  late final VowelTemplateExtractor _extractor;

  LipSyncCalibrationService({
    VoiceService? voiceService,
    VowelProfileStore? store,
    this.mfccConfig = MfccConfig.sr16k,
  }) : voiceService = voiceService ?? VoiceService(),
       store = store ?? VowelProfileStore() {
    _extractor = VowelTemplateExtractor(mfccConfig);
  }

  String _profileKeyForConfig(ApiConfig config) => VowelProfile.buildStorageKey(
    provider: config.provider,
    modelName: config.modelName,
    voiceId: voiceService.effectiveVoiceIdFor(config),
    sampleRate: mfccConfig.sampleRate,
    frameSize: mfccConfig.frameSize,
    hopSize: mfccConfig.hopSize,
  );

  /// 加载当前 TTS 音色已缓存的模板（不存在返回 null）。
  Future<VowelProfile?> loadSavedProfile() async {
    final config = await voiceService.refreshTtsConfig();
    if (config == null) return null;
    return store.load(_profileKeyForConfig(config));
  }

  /// 用当前 TTS 配置自动合成五个元音，生成并持久化模板。
  Future<VowelProfile> calibrateCurrentVoice({
    void Function(String progress)? onProgress,
  }) async {
    final config = await voiceService.refreshTtsConfig();
    if (config == null) {
      throw const LipSyncCalibrationException('请先在 TTS 配置页配置并启用文字转语音服务');
    }

    final templates = <Vowel, List<double>>{};
    TtsPcmAudio? firstAudio;
    var totalUsedFrames = 0;

    for (final vowel in Vowel.values) {
      onProgress?.call('正在合成「${vowel.example}」参考音（${vowel.letter}）...');
      final audio = await voiceService.synthesizePcm(
        vowel.calibrationText,
        sampleRate: mfccConfig.sampleRate,
      );
      firstAudio ??= audio;
      final samples = pcm16LeToFloat(audio.bytes);
      final extracted = _extractor.extract(samples);
      templates[vowel] = extracted.template;
      totalUsedFrames += extracted.usedFrameCount;
      onProgress?.call(
        '${vowel.letter} 完成：采用 ${extracted.usedFrameCount} 帧稳定音频',
      );
    }

    final audio = firstAudio!;
    final profile = VowelProfile(
      provider: audio.provider,
      modelName: audio.modelName,
      voiceId: audio.voiceId,
      sampleRate: mfccConfig.sampleRate,
      frameSize: mfccConfig.frameSize,
      hopSize: mfccConfig.hopSize,
      templates: templates,
      createdAt: DateTime.now(),
    );
    await store.save(profile);
    onProgress?.call('校准完成：共采用 $totalUsedFrames 帧');
    return profile;
  }
}
