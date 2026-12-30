import 'dart:async';
import 'dart:convert';
import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../models/app_settings.dart';
import '../services/storage_service.dart';
import '../utils/constants.dart';
import 'lip_sync/lip_sync_types.dart';
import 'lip_sync/mfcc_analyzer.dart';
import 'lip_sync/tts_pcm_audio.dart';
import 'lip_sync/vowel_profile.dart';

export 'lip_sync/tts_pcm_audio.dart';

class _LipSyncCacheEntry {
  final Uint8List wavBytes;
  final List<LipSyncAnalyzedFrame> frames;
  final int durationMs;

  const _LipSyncCacheEntry({
    required this.wavBytes,
    required this.frames,
    required this.durationMs,
  });
}

class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal() {
    // 监听播放器状态，供 Live2D 对口型等外部功能感知播放状态
    _audioPlayer.onPlayerStateChanged.listen((state) {
      isPlaying.value = state == PlayerState.playing;
      if (state == PlayerState.playing) {
        _playbackClock
          ..reset()
          ..start();
        _playbackClockOffset = Duration.zero;
      } else if (_playbackClock.isRunning) {
        _playbackClock.stop();
      }
    });
    _audioPlayer.onPlayerComplete.listen((_) {
      isPlaying.value = false;
      if (_playbackClock.isRunning) _playbackClock.stop();
      lipSyncPlayback.value = null;
    });
    _audioPlayer.onPositionChanged.listen((position) {
      if (_playbackClock.isRunning) {
        _playbackClockOffset = position - _playbackClock.elapsed;
      }
    });
  }

  final AudioPlayer _audioPlayer = AudioPlayer();
  ApiConfig? _currentTtsConfig;

  /// 当前是否正在播放 TTS 音频（Live2D 对口型依赖此状态）
  final ValueNotifier<bool> isPlaying = ValueNotifier(false);

  /// 实时元音口型时间线。仅在使用 [textToSpeechWithLipSync] 且已校准时非空。
  final ValueNotifier<LipSyncPlaybackData?> lipSyncPlayback = ValueNotifier(
    null,
  );

  /// 陪伴页 Live2D 模型可见且已加载时由 Live2DOverlay 设置为 true。
  /// 为 false 时 companion 朗读退回普通 MP3，不产生额外分析开销。
  bool lipSyncRequested = false;

  final Stopwatch _playbackClock = Stopwatch();
  Duration _playbackClockOffset = Duration.zero;

  /// 当前 TTS 播放位置，用 Stopwatch 插值并用 onPositionChanged 校正。
  Duration get playbackPosition {
    final position = _playbackClock.elapsed + _playbackClockOffset;
    if (position.isNegative) return Duration.zero;
    final data = lipSyncPlayback.value;
    if (data != null) {
      final maxPosition = Duration(milliseconds: data.durationMs);
      if (position > maxPosition) return maxPosition;
    }
    return position;
  }

  // 新增：LRU缓存，最多10条
  final LinkedHashMap<int, Uint8List> _audioCache = LinkedHashMap();

  // 实时口型播放的 WAV 与逐帧分类缓存（与普通 MP3 缓存分离）。
  final LinkedHashMap<int, _LipSyncCacheEntry> _lipSyncCache = LinkedHashMap();

  /// 初始化并加载TTS配置
  Future<void> initialize() async {
    await _loadTtsConfig();
  }

  /// 重新读取当前 TTS 配置并返回，供设置保存后立即生效的调用方使用。
  Future<ApiConfig?> refreshTtsConfig() async {
    await _loadTtsConfig();
    return _currentTtsConfig;
  }

  /// 加载TTS配置
  Future<void> _loadTtsConfig() async {
    try {
      // 获取所有TTS配置（跳过未填写 API Key 或 provider 无效的配置）
      final configs = await IsarStorageService.getApiConfigs();
      final ttsConfigs = configs
          .where(
            (c) =>
                c.type == 'tts' &&
                c.apiKey.isNotEmpty &&
                ApiConstants.ttsUrls.containsKey(c.provider),
          )
          .toList();
      if (ttsConfigs.isEmpty) {
        _currentTtsConfig = null;
        debugPrint('没有找到文字转语音配置，请先添加配置');
        return;
      }
      // 查找默认配置或使用第一个
      _currentTtsConfig = ttsConfigs.firstWhere(
        (config) => config.isDefault,
        orElse: () => ttsConfigs.first,
      );
    } catch (e) {
      debugPrint('Error loading TTS config: $e');
    }
  }

  // 预处理文本
  String _preprocessText(String text) {
    return text.replaceAll(RegExp(r'[\(（].*?[\)）]'), '\n');
  }

  /// 剥离思考标签（`<thinking>…</thinking>` / `<think>…</think>`），支持跨行多段
  String _stripThinking(String text) {
    return text
        .replaceAll(RegExp(r'<thinking>[\s\S]*?</thinking>'), '')
        .replaceAll(RegExp(r'<think>[\s\S]*?</think>'), '')
        .trim();
  }

  /// 调用文字转语音API并播放语音
  Future<void> textToSpeech(String text, int messageId) async {
    try {
      if (_currentTtsConfig == null) {
        // 懒加载：部分调用方（如陪伴页）可能未先调用 initialize()，
        // 此处兜底重新读取 TTS 配置，避免"没有配置"误报
        await _loadTtsConfig();
      }
      if (_currentTtsConfig == null) {
        throw Exception('没有配置文字转语音服务，请前往API设置页面配置');
      }

      // 1. 先查缓存
      if (_audioCache.containsKey(messageId)) {
        await _playAudio(_audioCache[messageId]!);
        return;
      }

      await _executeOnMainThread(() async {
        final audioBytes = await _synthesizeAudioBytes(text);

        // 3. 缓存音频，超出10条移除最早的
        // 注意：messageId 为 0（未关联具体消息）时不缓存，
        // 避免多条回复共用 key 0 导致后续命中旧音频缓存
        if (messageId != 0) {
          _audioCache[messageId] = audioBytes;
          if (_audioCache.length > 10) {
            _audioCache.remove(_audioCache.keys.first);
          }
        }

        // 4. 播放
        // 普通 MP3 朗读没有元音时间线，Live2D 会回退到 Talk 动作。
        lipSyncPlayback.value = null;
        await _playAudio(audioBytes);
      });
    } catch (e) {
      if (_isNoReadableTextError(e)) {
        // 纯表情/符号等文本可能无法被 TTS 解析出可读文字；用户本来也听不到
        // 有意义的声音，直接跳过本次朗读，不向调用方抛出异常。
        debugPrint('TTS 未解析出可朗读文字，已跳过朗读: $e');
        return;
      }
      debugPrint('语音合成错误: $e');
      rethrow;
    }
  }

  /// 陪伴页专用：播放 TTS 文本，并在播放期间提供实时元音口型时间线。
  ///
  /// - 仅当 [lipSyncRequested] 为 true 且当前 TTS 配置有已校准模板时走
  ///   PCM → WAV + MFCC 分类路径；
  /// - 否则自动退回普通 [textToSpeech]（MP3 + Talk 嘴巴动作）；
  /// - 消息音频分析结果按 messageId 缓存，重播不会重复请求 TTS。
  Future<void> textToSpeechWithLipSync(String text, int messageId) async {
    try {
      if (_currentTtsConfig == null) {
        await _loadTtsConfig();
      }
      final config = _currentTtsConfig;
      if (config == null) {
        throw Exception('没有配置文字转语音服务，请前往API设置页面配置');
      }
      if (!lipSyncRequested) {
        await textToSpeech(text, messageId);
        return;
      }

      var entry = messageId != 0 ? _lipSyncCache[messageId] : null;
      if (entry == null) {
        final configAtLoad = _currentTtsConfig!;
        final profileKey = VowelProfile.buildStorageKey(
          provider: configAtLoad.provider,
          modelName: configAtLoad.modelName,
          voiceId: effectiveVoiceIdFor(configAtLoad),
          sampleRate: MfccConfig.sr16k.sampleRate,
          frameSize: MfccConfig.sr16k.frameSize,
          hopSize: MfccConfig.sr16k.hopSize,
        );
        final profile = await VowelProfileStore().load(profileKey);
        if (profile == null) {
          debugPrint('实时口型: 当前 TTS 音色没有元音模板，回退 Talk 动作');
          await textToSpeech(text, messageId);
          return;
        }

        final pcmBytes = await _synthesizeAudioBytes(
          text,
          format: 'pcm',
          sampleRate: MfccConfig.sr16k.sampleRate,
        );
        if (pcmBytes.isEmpty) {
          throw Exception('TTS 未返回音频数据');
        }
        final samples = pcm16LeToFloat(pcmBytes);
        final analyzer = MfccAnalyzer(MfccConfig.sr16k);
        final classifier = VowelClassifier(profile);
        final frames = analyzer
            .analyze(samples)
            .map(
              (frame) => LipSyncAnalyzedFrame(
                frame: frame,
                classification: classifier.classify(frame),
              ),
            )
            .toList(growable: false);
        if (frames.isEmpty) {
          debugPrint('实时口型: TTS 音频太短，回退 Talk 动作');
          await textToSpeech(text, messageId);
          return;
        }

        final sampleRate = MfccConfig.sr16k.sampleRate;
        final durationMs = ((pcmBytes.lengthInBytes ~/ 2) / sampleRate * 1000)
            .round();
        entry = _LipSyncCacheEntry(
          wavBytes: pcm16MonoToWav(pcmBytes, sampleRate: sampleRate),
          frames: frames,
          durationMs: durationMs,
        );
        if (messageId != 0) {
          _lipSyncCache[messageId] = entry;
          if (_lipSyncCache.length > 5) {
            _lipSyncCache.remove(_lipSyncCache.keys.first);
          }
        }
      }

      lipSyncPlayback.value = LipSyncPlaybackData(
        frames: entry.frames,
        durationMs: entry.durationMs,
      );
      await _playAudio(entry.wavBytes);
    } catch (e) {
      if (_isNoReadableTextError(e)) {
        debugPrint('实时口型 TTS 未解析出可朗读文字，已跳过: $e');
        lipSyncPlayback.value = null;
        return;
      }
      debugPrint('实时口型 TTS 播放失败: $e');
      lipSyncPlayback.value = null;
      rethrow;
    }
  }

  /// 豆包 TTS 在文本没有任何可朗读字符时返回业务错误 45002001。
  static bool _isNoReadableTextError(Object error) {
    final text = error.toString();
    return text.contains('45002001') && text.contains('No readable text');
  }

  /// 合成 raw PCM（默认 16kHz 单声道 16-bit LE），不播放、不写入消息缓存。
  ///
  /// 用于元音口型自动校准。请求使用与正常朗读相同的 TTS
  /// 提供商、模型、音色和语音设置。
  Future<TtsPcmAudio> synthesizePcm(
    String text, {
    int sampleRate = 16000,
  }) async {
    await _loadTtsConfig();
    final config = _currentTtsConfig;
    if (config == null) {
      throw Exception('没有配置文字转语音服务，请前往API设置页面配置');
    }
    final bytes = await _synthesizeAudioBytes(
      text,
      format: 'pcm',
      sampleRate: sampleRate,
    );
    if (bytes.isEmpty) {
      throw Exception('TTS 未返回音频数据');
    }
    return TtsPcmAudio(
      bytes: bytes,
      sampleRate: sampleRate,
      provider: config.provider,
      modelName: config.modelName,
      voiceId: effectiveVoiceIdFor(config),
    );
  }

  /// 当前配置实际使用的音色 ID（未配置时与请求体使用相同的默认值）。
  String effectiveVoiceIdFor(ApiConfig config) {
    final configured = config.voiceId;
    if (configured != null && configured.isNotEmpty) return configured;
    if (config.provider.startsWith('speech')) return 'male-qn-qingse';
    if (config.provider == 'seed-tts-2.0') {
      return 'zh_female_cancan_mars_bigtts';
    }
    return '';
  }

  /// 发起一次 TTS HTTP 请求并返回音频字节。
  ///
  /// 调用前必须确保 [_currentTtsConfig] 非空。默认参数保持原有 MP3 播放
  /// 行为；[format] 为 `pcm` 时用于离线分析。
  Future<Uint8List> _synthesizeAudioBytes(
    String text, {
    String format = 'mp3',
    int? sampleRate,
  }) async {
    final config = _currentTtsConfig!;
    final provider = config.provider;
    final apiUrl = ApiConstants.ttsUrls[provider] ?? '';
    final apiKey = config.apiKey;
    if (apiUrl.isEmpty) {
      throw Exception('无效的TTS提供商: $provider');
    }

    text = _stripThinking(text);
    text = _preprocessText(text);
    final effectiveSampleRate =
        sampleRate ?? (provider.startsWith('speech') ? 32000 : 24000);
    final headers = <String, String>{'Content-Type': 'application/json'};

    if (provider.startsWith('speech')) {
      // MiniMax 系列模型（speech-2.8-hd / speech-2.8-turbo / speech-2.6-* / speech-02-*）
      final requestBody = _buildMiniMaxRequestBody(
        text,
        format: format,
        sampleRate: effectiveSampleRate,
      );
      headers['Authorization'] = 'Bearer $apiKey';
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: headers,
        body: jsonEncode(requestBody),
      );
      if (response.statusCode != 200) {
        throw Exception('TTS API错误: ${response.statusCode}\n${response.body}');
      }
      return _processResponse(response);
    }

    if (provider == 'seed-tts-2.0') {
      // 豆包（火山引擎单向流式语音合成，X-Api-Key 单头鉴权）
      final requestBody = _buildDoubaoRequestBody(
        text,
        format: format,
        sampleRate: effectiveSampleRate,
      );
      headers['X-Api-Key'] = apiKey;
      headers['X-Api-Resource-Id'] = 'seed-tts-2.0';
      headers['X-Api-Request-Id'] = _generateRequestId();
      return _requestDoubaoStream(apiUrl, headers, requestBody);
    }

    throw Exception('不支持的TTS提供商: $provider');
  }

  /// 构建MiniMax请求体
  Map<String, dynamic> _buildMiniMaxRequestBody(
    String text, {
    String format = 'mp3',
    int sampleRate = 32000,
  }) {
    return {
      "model": _currentTtsConfig!.provider.isNotEmpty
          ? _currentTtsConfig!.provider
          : "speech-02-turbo",
      "text": text,
      "stream": false,
      "voice_setting": {
        // 使用配置的音色；未配置时使用默认中文音色
        "voice_id": effectiveVoiceIdFor(_currentTtsConfig!),
        "speed": 1,
        "vol": 1,
        "pitch": 0,
        "latex_read": true,
        "emotion": "sad",
      },
      "audio_setting": {
        "sample_rate": sampleRate,
        if (format == 'mp3') "bitrate": 128000,
        "format": format,
        "channel": 1,
      },
    };
  }

  /// 构建豆包（火山引擎单向流式语音合成）请求体
  /// 参考文档：POST /api/v3/tts/unidirectional
  Map<String, dynamic> _buildDoubaoRequestBody(
    String text, {
    String format = 'mp3',
    int sampleRate = 24000,
  }) {
    return {
      "req_params": {
        "text": text,
        // 使用配置的音色；未配置时使用默认中文音色
        "speaker": effectiveVoiceIdFor(_currentTtsConfig!),
        "audio_params": {"format": format, "sample_rate": sampleRate},
      },
    };
  }

  /// 生成客户端请求 ID（X-Api-Request-Id）
  String _generateRequestId() {
    final now = DateTime.now().microsecondsSinceEpoch;
    final rand = Random().nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return '$now-$rand';
  }

  /// 调用豆包单向流式语音合成接口，读取所有音频 chunk 并拼接为完整音频
  Future<Uint8List> _requestDoubaoStream(
    String apiUrl,
    Map<String, String> headers,
    Map<String, dynamic> requestBody,
  ) async {
    final client = http.Client();
    try {
      final request = http.Request('POST', Uri.parse(apiUrl));
      request.headers.addAll(headers);
      request.body = jsonEncode(requestBody);

      final streamed = await client.send(request);
      if (streamed.statusCode != 200) {
        final body = await streamed.stream.bytesToString();
        throw Exception('豆包TTS API错误: ${streamed.statusCode}\n$body');
      }

      // HTTP Chunked：每行一个 JSON，data 字段为 base64 音频块
      final builder = BytesBuilder(copy: false);
      await for (final line
          in streamed.stream
              .transform(utf8.decoder)
              .transform(const LineSplitter())) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;
        final Map<String, dynamic> chunk;
        try {
          chunk = jsonDecode(trimmed) as Map<String, dynamic>;
        } catch (_) {
          continue; // 非 JSON 行（如空行/心跳）跳过
        }
        final code = chunk['code'];
        // 火山引擎流式接口成功码为 0（文档示例）或 20000000（实际返回），
        // 其余视为业务错误
        if (code != null && code != 0 && code != 20000000) {
          throw Exception('豆包TTS错误: $code ${chunk['message']}');
        }
        final data = chunk['data'];
        if (data is String && data.isNotEmpty) {
          builder.add(base64Decode(data));
        }
      }

      final audio = builder.takeBytes();
      if (audio.isEmpty) {
        throw Exception('无效的响应: 缺少音频数据');
      }
      return audio;
    } finally {
      client.close();
    }
  }

  /// 处理API响应（MiniMax 非流式）
  Uint8List _processResponse(http.Response response) {
    final Map<String, dynamic> responseData = jsonDecode(response.body);

    // MiniMax：data.audio 为 hex 字符串
    if (responseData['data'] != null && responseData['data']['audio'] != null) {
      final String audioHex = responseData['data']['audio'];
      return _hexToBytes(audioHex);
    }

    throw Exception('无效的响应: 缺少音频数据');
  }

  /// 将Hex字符串转换为字节数据
  Uint8List _hexToBytes(String hex) {
    final List<int> bytes = [];
    for (int i = 0; i < hex.length; i += 2) {
      bytes.add(int.parse(hex.substring(i, i + 2), radix: 16));
    }
    return Uint8List.fromList(bytes);
  }

  /// 播放音频
  Future<void> _playAudio(Uint8List audioBytes) async {
    await _executeOnMainThread(() async {
      try {
        await _audioPlayer.stop();
        await _audioPlayer.play(BytesSource(audioBytes));
      } catch (e) {
        debugPrint('播放音频错误: $e');
        rethrow;
      }
    });
  }

  Future<void> _executeOnMainThread(Future Function() task) async {
    WidgetsFlutterBinding.ensureInitialized();

    if (kIsWeb) {
      return task();
    } else {
      final completer = Completer<void>();
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          await task();
          completer.complete();
        } catch (e) {
          completer.completeError(e);
        }
      });
      // 单纯注册 postFrameCallback 不会主动请求新帧：页面完全静止（例如
      // 陪伴页挂机自动朗读主动消息）时，回调会一直等到用户点击按钮触发
      // 界面重建才执行。这里显式请求一帧，让朗读立即开始。
      WidgetsBinding.instance.scheduleFrame();
      return completer.future;
    }
  }

  /// 获取当前TTS配置
  ApiConfig? get currentTtsConfig => _currentTtsConfig;

  /// 停止播放
  Future<void> stop() async {
    isPlaying.value = false;
    if (_playbackClock.isRunning) _playbackClock.stop();
    lipSyncPlayback.value = null;
    await _audioPlayer.stop();
  }

  /// 释放资源
  Future<void> dispose() async {
    await _audioPlayer.dispose();
  }
}
