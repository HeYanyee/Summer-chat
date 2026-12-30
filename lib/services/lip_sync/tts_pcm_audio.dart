import 'dart:typed_data';

/// 离线音频分析用的 TTS PCM 结果。
///
/// 当前实现请求单声道 16-bit signed little-endian raw PCM，采样率由
/// [sampleRate] 指定（元音校准使用 16kHz）。
class TtsPcmAudio {
  final Uint8List bytes;
  final int sampleRate;
  final String provider;
  final String modelName;
  final String voiceId;

  const TtsPcmAudio({
    required this.bytes,
    required this.sampleRate,
    required this.provider,
    required this.modelName,
    required this.voiceId,
  });
}
