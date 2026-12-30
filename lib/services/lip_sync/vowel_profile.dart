import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'mfcc_analyzer.dart';

/// 元音口型分类目标（与 uLipSync 的 A/I/U/E/O 相同）。
enum Vowel { a, i, u, e, o }

extension VowelInfo on Vowel {
  /// 用于显示/调试的单字母。
  String get letter => switch (this) {
    Vowel.a => 'A',
    Vowel.i => 'I',
    Vowel.u => 'U',
    Vowel.e => 'E',
    Vowel.o => 'O',
  };

  /// 用于校准的单个汉字示例。
  String get example => switch (this) {
    Vowel.a => '啊',
    Vowel.i => '衣',
    Vowel.u => '乌',
    Vowel.e => '诶',
    Vowel.o => '哦',
  };

  /// 自动校准文本：把同一个元音重复足够多次，得到稳定、持续的发声段。
  String get calibrationText => List.filled(14, example).join();
}

/// 某个 TTS 音色的 A/I/U/E/O MFCC 模板集合。
class VowelProfile {
  static const int schemaVersion = 1;

  final String provider;
  final String modelName;
  final String voiceId;
  final int sampleRate;
  final int frameSize;
  final int hopSize;
  final DateTime createdAt;
  final Map<Vowel, List<double>> templates;

  VowelProfile({
    required this.provider,
    required this.modelName,
    required this.voiceId,
    required this.sampleRate,
    required this.frameSize,
    required this.hopSize,
    required Map<Vowel, List<double>> templates,
    required DateTime createdAt,
  }) : createdAt = createdAt.toUtc(),
       templates = Map<Vowel, List<double>>.unmodifiable({
         for (final entry in templates.entries)
           entry.key: List<double>.unmodifiable(entry.value),
       });

  /// 不同 TTS 音色、模型、采样率或分析参数对应的模板互不复用。
  String get storageKey => buildStorageKey(
    provider: provider,
    modelName: modelName,
    voiceId: voiceId,
    sampleRate: sampleRate,
    frameSize: frameSize,
    hopSize: hopSize,
  );

  static String buildStorageKey({
    required String provider,
    required String modelName,
    required String voiceId,
    required int sampleRate,
    required int frameSize,
    required int hopSize,
  }) =>
      '$provider|$modelName|$voiceId|$sampleRate|$frameSize|$hopSize|v$schemaVersion';

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'provider': provider,
    'modelName': modelName,
    'voiceId': voiceId,
    'sampleRate': sampleRate,
    'frameSize': frameSize,
    'hopSize': hopSize,
    'createdAt': createdAt.toIso8601String(),
    'templates': {
      for (final entry in templates.entries) entry.key.name: entry.value,
    },
  };

  factory VowelProfile.fromJson(Map<String, dynamic> json) {
    final version = json['schemaVersion'];
    if (version != schemaVersion) {
      throw FormatException('不支持的元音模板版本: $version');
    }
    final rawTemplates = json['templates'];
    if (rawTemplates is! Map) {
      throw const FormatException('元音模板缺少 templates');
    }

    final templates = <Vowel, List<double>>{};
    for (final vowel in Vowel.values) {
      final raw = rawTemplates[vowel.name];
      if (raw is! List) {
        throw FormatException('元音模板缺少 ${vowel.name}');
      }
      templates[vowel] = raw
          .map((v) {
            if (v is! num || !v.toDouble().isFinite) {
              throw FormatException('元音模板 ${vowel.name} 含非法数值');
            }
            return v.toDouble();
          })
          .toList(growable: false);
    }

    return VowelProfile(
      provider: json['provider'] as String,
      modelName: json['modelName'] as String,
      voiceId: json['voiceId'] as String,
      sampleRate: (json['sampleRate'] as num).toInt(),
      frameSize: (json['frameSize'] as num).toInt(),
      hopSize: (json['hopSize'] as num).toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      templates: templates,
    );
  }
}

/// 单帧的分类结果，权重总和为 1。
class VowelClassification {
  final Vowel topVowel;
  final double confidence;
  final Map<Vowel, double> weights;

  const VowelClassification({
    required this.topVowel,
    required this.confidence,
    required this.weights,
  });

  String get topLetter => topVowel.letter;
}

/// 把 MFCC 帧与 [VowelProfile] 模板比较，得到 A/I/U/E/O 权重。
///
/// 相似度公式来自 uLipSync 默认的 L2 距离：`score = 10^(-distance)`，
/// 再做归一化。为避免极端距离导致浮点下溢，先减去最大 log10 score 再求幂。
class VowelClassifier {
  final VowelProfile profile;

  const VowelClassifier(this.profile);

  VowelClassification classify(MfccFrame frame) {
    final logScores = <Vowel, double>{};
    var maxLogScore = double.negativeInfinity;

    for (final vowel in Vowel.values) {
      final template = profile.templates[vowel];
      if (template == null || template.length != frame.coefficients.length) {
        throw StateError('元音模板与当前 MFCC 配置不匹配: $vowel');
      }
      var sumSquares = 0.0;
      for (var i = 0; i < template.length; i++) {
        final diff = frame.coefficients[i] - template[i];
        sumSquares += diff * diff;
      }
      final distance = math.sqrt(sumSquares / template.length);
      final logScore = -distance;
      logScores[vowel] = logScore;
      if (logScore > maxLogScore) maxLogScore = logScore;
    }

    var sum = 0.0;
    final rawWeights = <Vowel, double>{};
    for (final vowel in Vowel.values) {
      // log10(score) = -distance，因此相对最大值的 score = 10^(logScore-max)。
      final weight = math.pow(10.0, logScores[vowel]! - maxLogScore).toDouble();
      rawWeights[vowel] = weight;
      sum += weight;
    }

    final weights = <Vowel, double>{};
    Vowel topVowel = Vowel.a;
    var topWeight = -1.0;
    for (final vowel in Vowel.values) {
      final weight = sum > 0
          ? rawWeights[vowel]! / sum
          : 1.0 / Vowel.values.length;
      weights[vowel] = weight;
      if (weight > topWeight) {
        topWeight = weight;
        topVowel = vowel;
      }
    }

    return VowelClassification(
      topVowel: topVowel,
      confidence: topWeight,
      weights: Map<Vowel, double>.unmodifiable(weights),
    );
  }
}

/// 把当前 TTS 音色的元音模板缓存到应用支持目录（或测试指定的目录）。
class VowelProfileStore {
  static const String _fileName = 'lip_sync_profiles.json';

  final Directory? directoryOverride;

  VowelProfileStore({this.directoryOverride});

  Future<Directory> _directory() async {
    final override = directoryOverride;
    if (override != null) return override;
    final base = await getApplicationSupportDirectory();
    return Directory('${base.path}${Platform.pathSeparator}lip_sync');
  }

  Future<File> _file() async {
    final dir = await _directory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return File('${dir.path}${Platform.pathSeparator}$_fileName');
  }

  Future<Map<String, dynamic>> _readAll() async {
    try {
      final file = await _file();
      if (!await file.exists()) return {};
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return decoded.cast<String, dynamic>();
    } catch (e) {
      debugPrint('读取元音模板缓存失败: $e');
    }
    return {};
  }

  Future<VowelProfile?> load(String key) async {
    final all = await _readAll();
    final raw = all[key];
    if (raw is! Map) return null;
    try {
      return VowelProfile.fromJson(raw.cast<String, dynamic>());
    } catch (e) {
      debugPrint('解析元音模板失败: $e');
      return null;
    }
  }

  Future<void> save(VowelProfile profile) async {
    final all = await _readAll();
    all[profile.storageKey] = profile.toJson();
    final file = await _file();
    await file.writeAsString(jsonEncode(all), flush: true);
  }

  Future<void> remove(String key) async {
    final all = await _readAll();
    if (all.remove(key) != null) {
      final file = await _file();
      await file.writeAsString(jsonEncode(all), flush: true);
    }
  }
}
