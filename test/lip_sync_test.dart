import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:summer/services/lip_sync/lip_sync_calibrator.dart';
import 'package:summer/services/lip_sync/lip_sync_mouth_mapper.dart';
import 'package:summer/services/lip_sync/lip_sync_types.dart';
import 'package:summer/services/lip_sync/mfcc_analyzer.dart';
import 'package:summer/services/lip_sync/vowel_profile.dart';

const int _sr = 16000;

/// Synthetic vowel-like signal: harmonic source filtered by three formant peaks.
List<double> _syntheticVowel(
  List<double> formants, {
  double f0 = 125,
  double seconds = 1.0,
  double vibrato = 0,
  bool silencePadding = true,
}) {
  const sampleRate = _sr;
  final count = (seconds * sampleRate).round();
  final samples = List<double>.filled(count, 0);
  var maxAbs = 0.0;
  for (var i = 0; i < count; i++) {
    final t = i / sampleRate;
    final frequency = f0 * (1 + vibrato * math.sin(2 * math.pi * 4.2 * t));
    var value = 0.0;
    for (var h = 1; h <= 36; h++) {
      final harmonic = frequency * h;
      if (harmonic > 5000) break;
      var gain = 0.0;
      for (var k = 0; k < formants.length; k++) {
        final center = formants[k];
        final width = 70.0 + 20.0 * k;
        final normalized = (harmonic - center) / width;
        gain += (k == 0 ? 1.0 : 0.6) * math.exp(-0.5 * normalized * normalized);
      }
      value += (1.0 / h) * gain * math.sin(2 * math.pi * harmonic * t + h);
    }
    // Smooth onset/release.
    final attack = (t / 0.04).clamp(0.0, 1.0);
    final release = ((seconds - t) / 0.08).clamp(0.0, 1.0);
    value *= attack * release;
    samples[i] = value;
    if (value.abs() > maxAbs) maxAbs = value.abs();
  }
  if (maxAbs > 0) {
    for (var i = 0; i < samples.length; i++) {
      samples[i] *= 0.25 / maxAbs;
    }
  }
  if (!silencePadding) return samples;

  final pad = List<double>.filled((0.15 * sampleRate).round(), 0);
  return [...pad, ...samples, ...pad];
}

const _formants = <Vowel, List<double>>{
  Vowel.a: [800, 1200, 2500],
  Vowel.i: [300, 2300, 3000],
  Vowel.u: [350, 800, 2400],
  Vowel.e: [500, 1800, 2500],
  Vowel.o: [500, 1000, 2400],
};

VowelProfile _buildSyntheticProfile() {
  final extractor = VowelTemplateExtractor();
  final templates = <Vowel, List<double>>{};
  for (final vowel in Vowel.values) {
    final samples = _syntheticVowel(_formants[vowel]!, f0: 125);
    final extracted = extractor.extract(samples);
    expect(extracted.usedFrameCount, greaterThan(10));
    templates[vowel] = extracted.template;
  }
  return VowelProfile(
    provider: 'synthetic',
    modelName: 'demo',
    voiceId: 'voice-1',
    sampleRate: MfccConfig.sr16k.sampleRate,
    frameSize: MfccConfig.sr16k.frameSize,
    hopSize: MfccConfig.sr16k.hopSize,
    templates: templates,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

void main() {
  test('PCM16 little-endian conversion round-trips', () {
    final source = List<double>.generate(
      100,
      (i) => math.sin(2 * math.pi * i / 18) * 0.8,
    );
    final bytes = floatToPcm16Le(source);
    expect(bytes.length, 200);
    final decoded = pcm16LeToFloat(bytes);
    expect(decoded.length, source.length);
    for (var i = 0; i < source.length; i++) {
      expect(decoded[i], closeTo(source[i], 1 / 32767));
    }
  });

  test('PCM16 mono is wrapped in a valid WAV header', () {
    final pcm = floatToPcm16Le(List<double>.filled(1600, 0.1));
    final wav = pcm16MonoToWav(pcm, sampleRate: 16000);
    final view = ByteData.sublistView(wav);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    expect(String.fromCharCodes(wav.sublist(36, 40)), 'data');
    expect(view.getUint16(22, Endian.little), 1); // mono
    expect(view.getUint32(24, Endian.little), 16000);
    expect(view.getUint16(34, Endian.little), 16);
    expect(view.getUint32(40, Endian.little), pcm.length);
    expect(wav.length, pcm.length + 44);
  });

  test('MFCC extracts finite frames with 20ms hop', () {
    final samples = _syntheticVowel(_formants[Vowel.a]!, seconds: 0.5);
    final frames = MfccAnalyzer(MfccConfig.sr16k).analyze(samples);
    expect(frames, isNotEmpty);
    expect(frames.first.coefficients.length, 12);
    expect(frames.any((frame) => frame.rms > 0), isTrue);
    for (final frame in frames) {
      expect(frame.coefficients.every((v) => v.isFinite), isTrue);
      expect(frame.rms, greaterThanOrEqualTo(0));
    }
    expect(frames[1].startSample - frames[0].startSample, 320);
  });

  test('MFCC classifier recognizes synthetic A/I/U/E/O', () {
    final profile = _buildSyntheticProfile();
    final classifier = VowelClassifier(profile);
    final analyzer = MfccAnalyzer(MfccConfig.sr16k);
    var total = 0;
    var correct = 0;

    // A different fundamental frequency tests formant-based generalization.
    for (final vowel in Vowel.values) {
      final samples = _syntheticVowel(_formants[vowel]!, f0: 155);
      final frames = analyzer.analyze(samples);
      final maxRms = frames.map((f) => f.rms).reduce(math.max);
      for (final frame in frames) {
        if (frame.rms < maxRms * 0.25) continue;
        final result = classifier.classify(frame);
        total++;
        if (result.topVowel == vowel) correct++;
      }
    }
    final accuracy = correct / total;
    // ignore: avoid_print
    print(
      'synthetic vowel classification: $correct/$total = '
      '${(accuracy * 100).toStringAsFixed(1)}%',
    );
    expect(accuracy, greaterThan(0.8));
  });

  test('VowelProfile round-trips through JSON and store', () async {
    final profile = _buildSyntheticProfile();
    final restored = VowelProfile.fromJson(profile.toJson());
    expect(restored.storageKey, profile.storageKey);
    expect(restored.templates[Vowel.o], profile.templates[Vowel.o]);

    final dir = await Directory.systemTemp.createTemp('lip_sync_test_');
    try {
      final store = VowelProfileStore(directoryOverride: dir);
      await store.save(profile);
      final loaded = await store.load(profile.storageKey);
      expect(loaded, isNotNull);
      expect(loaded!.voiceId, 'voice-1');
      expect(loaded.templates[Vowel.a], profile.templates[Vowel.a]);
      await store.remove(profile.storageKey);
      expect(await store.load(profile.storageKey), isNull);
    } finally {
      if (await dir.exists()) await dir.delete(recursive: true);
    }
  });

  test('mouth mapper gates silence and maps vowel weights to parameters', () {
    final profile = _buildSyntheticProfile();
    final classifier = VowelClassifier(profile);
    final samples = _syntheticVowel(_formants[Vowel.a]!, f0: 155, seconds: 0.5);
    final analyzed = MfccAnalyzer(MfccConfig.sr16k)
        .analyze(samples)
        .map(
          (frame) => LipSyncAnalyzedFrame(
            frame: frame,
            classification: classifier.classify(frame),
          ),
        )
        .toList();
    final mapper = LipSyncMouthMapper(analyzed);
    final silent = mapper.parametersForFrame(analyzed.first);
    expect(silent.values.every((v) => v == 0), isTrue);
    expect(mapper.frameIndexAt(Duration.zero), isNull);

    final activeIndex = analyzed.indexWhere(
      (item) => item.rms >= mapper.activeThreshold,
    );
    final active = analyzed[activeIndex];
    final params = mapper.parametersForFrame(active);
    expect(params.keys.toSet(), {
      'ParamMouthOpenY',
      'ParamA',
      'ParamI',
      'ParamU',
      'ParamE',
      'ParamO',
    });
    expect(params['ParamMouthOpenY'], greaterThan(0));
    expect(params['ParamMouthOpenY'], lessThanOrEqualTo(1));
    expect(params['ParamA']!, greaterThan(params['ParamI']!));
    final vowelSum =
        params['ParamA']! +
        params['ParamI']! +
        params['ParamU']! +
        params['ParamE']! +
        params['ParamO']!;
    expect(vowelSum, closeTo(params['ParamMouthOpenY']!, 1e-9));

    final centerMicros = (active.frame.timeSeconds * 1000000).round();
    expect(
      mapper.frameIndexAt(Duration(microseconds: centerMicros)),
      activeIndex,
    );
  });
}
