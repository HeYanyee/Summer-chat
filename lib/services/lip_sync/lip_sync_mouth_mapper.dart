import 'dart:math' as math;

import 'lip_sync_types.dart';
import 'mfcc_analyzer.dart';
import 'vowel_profile.dart';

/// 把逐帧元音分类结果映射成 Live2D 口型参数覆盖值。
///
/// 初始映射：
/// - `ParamMouthOpenY` = 归一化音量 × 嘴型增益（上限 1）；
/// - `ParamA/I/U/E/O` = 对应元音权重 × 归一化音量 × 嘴型增益；
/// - 静音帧全部为 0。
///
/// `ParamMouthForm` 暂不覆盖，让 Idle 动作继续控制表情；后续可在真机预览中
/// 根据 Rafael 的实际表现调整缩放系数或增加嘴型参数。
class LipSyncMouthMapper {
  /// 口型幅度增益。1.3 表示在不超过参数上限的前提下整体放大约 30%。
  static const double mouthAmplitudeGain = 1.3;

  final List<LipSyncAnalyzedFrame> frames;
  final double maxRms;
  final double activeThreshold;

  LipSyncMouthMapper(this.frames)
    : maxRms = frames.isEmpty
          ? 0
          : frames.map((frame) => frame.rms).reduce(math.max),
      activeThreshold = frames.isEmpty
          ? 0
          : math.max(
              0.003,
              frames.map((frame) => frame.rms).reduce(math.max) * 0.12,
            );

  double _volumeFor(LipSyncAnalyzedFrame frame) {
    if (frame.rms < activeThreshold) return 0;
    final span = maxRms - activeThreshold;
    if (span <= 1e-9) return 0;
    return ((frame.rms - activeThreshold) / span).clamp(0.0, 1.0);
  }

  /// 给定播放位置，返回其帧中心已到达的最后一帧的索引。
  /// 音频刚开头（第一帧中心之前）或超出最后一帧时返回 null。
  int? frameIndexAt(Duration position) {
    if (frames.isEmpty) return null;
    final config = MfccConfig.sr16k;
    final positionSamples =
        position.inMicroseconds / 1000000.0 * config.sampleRate;
    final index = ((positionSamples - config.frameSize / 2) / config.hopSize)
        .floor();
    if (index < 0 || index >= frames.length) return null;
    return index;
  }

  /// 返回一帧对应的覆盖参数。没有可发声帧时全部为 0，让嘴巴闭合。
  Map<String, double> parametersForFrame(LipSyncAnalyzedFrame? frame) {
    if (frame == null) {
      return _zeroParameters;
    }
    final volume = (_volumeFor(frame) * mouthAmplitudeGain).clamp(0.0, 1.0);
    if (volume <= 0) return _zeroParameters;
    final weights = frame.classification.weights;
    return {
      'ParamMouthOpenY': volume,
      'ParamA': weights[Vowel.a]! * volume,
      'ParamI': weights[Vowel.i]! * volume,
      'ParamU': weights[Vowel.u]! * volume,
      'ParamE': weights[Vowel.e]! * volume,
      'ParamO': weights[Vowel.o]! * volume,
    };
  }

  static const Map<String, double> _zeroParameters = {
    'ParamMouthOpenY': 0,
    'ParamA': 0,
    'ParamI': 0,
    'ParamU': 0,
    'ParamE': 0,
    'ParamO': 0,
  };
}
