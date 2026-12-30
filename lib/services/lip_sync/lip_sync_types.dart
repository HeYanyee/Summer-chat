import 'mfcc_analyzer.dart';
import 'vowel_profile.dart';

class LipSyncAnalyzedFrame {
  final MfccFrame frame;
  final VowelClassification classification;

  const LipSyncAnalyzedFrame({
    required this.frame,
    required this.classification,
  });

  double get timeSeconds => frame.timeSeconds;
  double get rms => frame.rms;
}

/// 正在播放的实时口型时间线（供 Live2D 层读取）。
class LipSyncPlaybackData {
  final List<LipSyncAnalyzedFrame> frames;
  final int durationMs;

  const LipSyncPlaybackData({required this.frames, required this.durationMs});
}
