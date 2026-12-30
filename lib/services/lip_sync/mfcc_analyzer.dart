import 'dart:math' as math;
import 'dart:typed_data';

/// MFCC 分析参数。
///
/// 默认值参考 uLipSync（MIT）的 16kHz / 12 MFCC / 30 Mel 通道配置；窗口长度
/// 1024 样本（64ms），hop 320 样本（20ms）用于得到约 50 帧/秒的连续输出。
class MfccConfig {
  final int sampleRate;
  final int frameSize;
  final int hopSize;
  final int mfccCount;
  final int melFilterCount;
  final double preEmphasis;

  const MfccConfig({
    required this.sampleRate,
    required this.frameSize,
    required this.hopSize,
    required this.mfccCount,
    required this.melFilterCount,
    this.preEmphasis = 0.97,
  });

  static const MfccConfig sr16k = MfccConfig(
    sampleRate: 16000,
    frameSize: 1024,
    hopSize: 320,
    mfccCount: 12,
    melFilterCount: 30,
  );
}

/// 一帧音频的 MFCC 特征与原始 RMS 音量。
class MfccFrame {
  final int startSample;
  final int frameSize;
  final int sampleRate;
  final double rms;
  final List<double> coefficients;

  const MfccFrame({
    required this.startSample,
    required this.frameSize,
    required this.sampleRate,
    required this.rms,
    required this.coefficients,
  });

  /// 该帧中心位置对应的时间（秒）。
  double get timeSeconds => (startSample + frameSize / 2) / sampleRate;

  @override
  String toString() =>
      'MfccFrame(t=$timeSeconds, rms=$rms, mfcc=$coefficients)';
}

class _MelBand {
  final int startIndex;
  final Float64List weights;

  const _MelBand(this.startIndex, this.weights);
}

/// 离线 MFCC 分析器（纯 Dart，无平台依赖）。
///
/// 算法移植自 uLipSync 的 MFCC 计算：RMS → 预加重 → Hamming 窗 → 归一化
/// → FFT → Mel 滤波器组 → 对数 → DCT，取第 1..mfccCount 个倒谱系数。
class MfccAnalyzer {
  final MfccConfig config;

  late final Float64List _hammingWindow;
  late final List<_MelBand> _melBands;

  MfccAnalyzer(this.config) {
    if (config.frameSize < 2 ||
        (config.frameSize & (config.frameSize - 1)) != 0) {
      throw ArgumentError.value(
        config.frameSize,
        'config.frameSize',
        'frameSize must be a power of two',
      );
    }
    if (config.hopSize <= 0 || config.hopSize > config.frameSize) {
      throw ArgumentError.value(config.hopSize, 'config.hopSize');
    }
    if (config.mfccCount <= 0 || config.mfccCount > config.melFilterCount) {
      throw ArgumentError.value(config.mfccCount, 'config.mfccCount');
    }

    _hammingWindow = Float64List(config.frameSize);
    for (var i = 0; i < config.frameSize; i++) {
      final x = i / (config.frameSize - 1);
      _hammingWindow[i] = 0.54 - 0.46 * math.cos(2 * math.pi * x);
    }
    _melBands = _buildMelBands();
  }

  /// 对 16kHz 单声道 PCM（[-1, 1]）滑窗计算 MFCC。
  ///
  /// 返回帧按时间顺序排列。静音帧保留为零 MFCC、RMS=0，由上层按音量门限
  /// 决定是否采用。
  List<MfccFrame> analyze(List<double> samples) {
    final frameSize = config.frameSize;
    if (samples.length < frameSize) return const [];

    final frames = <MfccFrame>[];
    final re = Float64List(frameSize);
    final im = Float64List(frameSize);
    final spectrum = Float64List(frameSize ~/ 2 + 1);
    final melDb = Float64List(config.melFilterCount);
    final coefficients = Float64List(config.mfccCount);

    for (
      var start = 0;
      start + frameSize <= samples.length;
      start += config.hopSize
    ) {
      var sumSquares = 0.0;
      for (var i = 0; i < frameSize; i++) {
        final sample = samples[start + i];
        sumSquares += sample * sample;
      }
      final rms = math.sqrt(sumSquares / frameSize);

      if (rms < 1e-9) {
        frames.add(
          MfccFrame(
            startSample: start,
            frameSize: frameSize,
            sampleRate: config.sampleRate,
            rms: 0,
            coefficients: List<double>.unmodifiable(coefficients),
          ),
        );
        continue;
      }

      // 预加重 + Hamming 窗（帧首样本保持原值，与 uLipSync 一致）。
      var maxAbs = 0.0;
      for (var i = 0; i < frameSize; i++) {
        final raw = samples[start + i];
        final emphasized = i == 0
            ? raw
            : raw - config.preEmphasis * samples[start + i - 1];
        final windowed = emphasized * _hammingWindow[i];
        re[i] = windowed;
        im[i] = 0;
        final absValue = windowed.abs();
        if (absValue > maxAbs) maxAbs = absValue;
      }

      if (maxAbs > 1e-12) {
        final inv = 1.0 / maxAbs;
        for (var i = 0; i < frameSize; i++) {
          re[i] *= inv;
        }
      }

      _fftInPlace(re, im);
      for (var k = 0; k <= frameSize ~/ 2; k++) {
        spectrum[k] = math.sqrt(re[k] * re[k] + im[k] * im[k]);
      }

      // Mel 滤波器组 + 10*log10，与 uLipSync 的功率转 dB 对应。
      for (var bandIndex = 0; bandIndex < _melBands.length; bandIndex++) {
        final band = _melBands[bandIndex];
        var sum = 0.0;
        for (var i = 0; i < band.weights.length; i++) {
          sum += band.weights[i] * spectrum[band.startIndex + i];
        }
        if (sum < 1e-12) sum = 1e-12;
        melDb[bandIndex] = 10.0 * math.log(sum) / math.ln10;
      }

      // DCT-II，跳过第 0 个系数。
      for (var c = 0; c < config.mfccCount; c++) {
        final k = c + 1;
        var sum = 0.0;
        for (var m = 0; m < config.melFilterCount; m++) {
          final angle = (m + 0.5) * k * math.pi / config.melFilterCount;
          sum += melDb[m] * math.cos(angle);
        }
        coefficients[c] = sum;
      }

      frames.add(
        MfccFrame(
          startSample: start,
          frameSize: frameSize,
          sampleRate: config.sampleRate,
          rms: rms,
          coefficients: List<double>.unmodifiable(coefficients),
        ),
      );
    }

    return frames;
  }

  List<_MelBand> _buildMelBands() {
    final fMax = config.sampleRate / 2.0;
    final melMax = _toMel(fMax);
    final nMax = config.frameSize ~/ 2;
    final df = fMax / nMax;
    final dMel = melMax / (config.melFilterCount + 1);
    final bands = <_MelBand>[];

    for (var n = 0; n < config.melFilterCount; n++) {
      final melBegin = dMel * n;
      final melCenter = dMel * (n + 1);
      final melEnd = dMel * (n + 2);

      final fBegin = _toHz(melBegin);
      final fCenter = _toHz(melCenter);
      final fEnd = _toHz(melEnd);

      final iBegin = (fBegin / df).ceil();
      final iCenter = (fCenter / df).round();
      final iEnd = math.min((fEnd / df).floor(), nMax);
      final start = iBegin + 1;

      if (iEnd < start) {
        bands.add(_MelBand(0, Float64List(0)));
        continue;
      }
      final weights = Float64List(iEnd - start + 1);
      for (var i = start; i <= iEnd; i++) {
        final f = df * i;
        final a = i < iCenter
            ? (f - fBegin) / (fCenter - fBegin)
            : (fEnd - f) / (fEnd - fCenter);
        weights[i - start] = a / ((fEnd - fBegin) * 0.5);
      }
      bands.add(_MelBand(start, weights));
    }
    return bands;
  }

  static double _toMel(double hz) => 1127.0 * math.log(hz / 700.0 + 1.0);

  static double _toHz(double mel) => 700.0 * (math.exp(mel / 1127.0) - 1.0);

  /// 原地 radix-2 FFT。
  static void _fftInPlace(Float64List re, Float64List im) {
    final n = re.length;
    var j = 0;
    for (var i = 1; i < n; i++) {
      var bit = n >> 1;
      for (; (j & bit) != 0; bit >>= 1) {
        j ^= bit;
      }
      j ^= bit;
      if (i < j) {
        final tr = re[i];
        re[i] = re[j];
        re[j] = tr;
        final ti = im[i];
        im[i] = im[j];
        im[j] = ti;
      }
    }

    for (var len = 2; len <= n; len <<= 1) {
      final angle = -2.0 * math.pi / len;
      final wLenRe = math.cos(angle);
      final wLenIm = math.sin(angle);
      final half = len >> 1;
      for (var i = 0; i < n; i += len) {
        var wRe = 1.0;
        var wIm = 0.0;
        for (var k = 0; k < half; k++) {
          final a = i + k;
          final b = a + half;
          final vRe = re[b] * wRe - im[b] * wIm;
          final vIm = re[b] * wIm + im[b] * wRe;
          final uRe = re[a];
          final uIm = im[a];
          re[a] = uRe + vRe;
          im[a] = uIm + vIm;
          re[b] = uRe - vRe;
          im[b] = uIm - vIm;
          final nextWRe = wRe * wLenRe - wIm * wLenIm;
          wIm = wRe * wLenIm + wIm * wLenRe;
          wRe = nextWRe;
        }
      }
    }
  }
}

/// 把 PCM signed 16-bit little-endian 转成 [-1, 1] 的 double 样本。
List<double> pcm16LeToFloat(Uint8List bytes) {
  final count = bytes.lengthInBytes ~/ 2;
  final data = ByteData.sublistView(bytes, 0, count * 2);
  final samples = List<double>.filled(count, 0);
  for (var i = 0; i < count; i++) {
    samples[i] = data.getInt16(i * 2, Endian.little) / 32768.0;
  }
  return samples;
}

/// 生成测试用的 PCM16 字节（与 [pcm16LeToFloat] 互逆）。
Uint8List floatToPcm16Le(Iterable<double> samples) {
  final list = samples.toList(growable: false);
  final data = ByteData(list.length * 2);
  for (var i = 0; i < list.length; i++) {
    final value = (list[i].clamp(-1.0, 1.0) * 32768.0).round().clamp(
      -32768,
      32767,
    );
    data.setInt16(i * 2, value, Endian.little);
  }
  return data.buffer.asUint8List();
}

/// 给 16kHz 单声道 16-bit PCM 套上 WAV 文件头，便于 audioplayers 直接播放。
Uint8List pcm16MonoToWav(Uint8List pcm, {int sampleRate = 16000}) {
  final dataLength = pcm.lengthInBytes + (pcm.lengthInBytes.isOdd ? 1 : 0);
  final out = Uint8List(44 + dataLength);
  final view = ByteData.sublistView(out);

  void ascii(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      out[offset + i] = text.codeUnitAt(i);
    }
  }

  ascii(0, 'RIFF');
  view.setUint32(4, 36 + dataLength, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  view.setUint32(16, 16, Endian.little);
  view.setUint16(20, 1, Endian.little); // PCM
  view.setUint16(22, 1, Endian.little); // mono
  view.setUint32(24, sampleRate, Endian.little);
  view.setUint32(28, sampleRate * 2, Endian.little); // byte rate
  view.setUint16(32, 2, Endian.little); // block align
  view.setUint16(34, 16, Endian.little); // bits per sample
  ascii(36, 'data');
  view.setUint32(40, dataLength, Endian.little);
  out.setRange(44, 44 + pcm.lengthInBytes, pcm);
  return out;
}
