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

class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal() {
    // 监听播放器状态，供 Live2D 对口型等外部功能感知播放状态
    _audioPlayer.onPlayerStateChanged.listen((state) {
      isPlaying.value = state == PlayerState.playing;
    });
    _audioPlayer.onPlayerComplete.listen((_) {
      isPlaying.value = false;
    });
  }

  final AudioPlayer _audioPlayer = AudioPlayer();
  ApiConfig? _currentTtsConfig;

  /// 当前是否正在播放 TTS 音频（Live2D 对口型依赖此状态）
  final ValueNotifier<bool> isPlaying = ValueNotifier(false);

  // 新增：LRU缓存，最多10条
  final LinkedHashMap<int, Uint8List> _audioCache = LinkedHashMap();

  /// 初始化并加载TTS配置
  Future<void> initialize() async {
    await _loadTtsConfig();
  }

  /// 加载TTS配置
  Future<void> _loadTtsConfig() async {
    try {
      // 获取所有TTS配置（跳过未填写 API Key 或 provider 无效的配置）
      final configs = await IsarStorageService.getApiConfigs();
      final ttsConfigs = configs
          .where((c) =>
              c.type == 'tts' &&
              c.apiKey.isNotEmpty &&
              ApiConstants.ttsUrls.containsKey(c.provider))
          .toList();
      if (ttsConfigs.isEmpty) {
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
        // 1. 获取API URL和密钥
        final apiUrl = ApiConstants.ttsUrls[_currentTtsConfig!.provider] ?? '';
        final apiKey = _currentTtsConfig!.apiKey;
        
        if (apiUrl.isEmpty) {
          throw Exception('无效的TTS提供商: ${_currentTtsConfig!.provider}');
        }

        // 2. 构建请求体（根据提供商调整）
        // 先剥离思考标签，再做文本预处理
        text = _stripThinking(text);
        text = _preprocessText(text);
        final provider = _currentTtsConfig!.provider;
        Map<String, String> headers = {'Content-Type': 'application/json'};
        final Uint8List audioBytes;
        if (provider.startsWith('speech')) {
          // MiniMax 系列模型（speech-2.8-hd / speech-2.8-turbo / speech-2.6-* / speech-02-*）
          final requestBody = _buildMiniMaxRequestBody(text);
          headers['Authorization'] = 'Bearer $apiKey';

          final response = await http.post(
            Uri.parse(apiUrl),
            headers: headers,
            body: jsonEncode(requestBody),
          );
          if (response.statusCode != 200) {
            throw Exception('TTS API错误: ${response.statusCode}\n${response.body}');
          }
          audioBytes = _processResponse(response);
        } else if (provider == 'seed-tts-2.0') {
          // 豆包（火山引擎单向流式语音合成，X-Api-Key 单头鉴权）
          final requestBody = _buildDoubaoRequestBody(text);
          headers['X-Api-Key'] = apiKey;
          headers['X-Api-Resource-Id'] = 'seed-tts-2.0';
          headers['X-Api-Request-Id'] = _generateRequestId();

          audioBytes = await _requestDoubaoStream(apiUrl, headers, requestBody);
        } else {
          throw Exception('不支持的TTS提供商: $provider');
        }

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
        await _playAudio(audioBytes);
      });
    } catch (e) {
      debugPrint('语音合成错误: $e');
      rethrow;
    }
  }

  /// 构建MiniMax请求体
  Map<String, dynamic> _buildMiniMaxRequestBody(String text) {
    return {
      "model": _currentTtsConfig!.provider.isNotEmpty
          ? _currentTtsConfig!.provider
          : "speech-02-turbo",
      "text": text,
      "stream": false,
      "voice_setting": {
        // 使用配置的音色；未配置时使用默认中文音色
        "voice_id": _currentTtsConfig!.voiceId ?? 'male-qn-qingse',
        "speed": 1,
        "vol": 1,
        "pitch": 0,
        "latex_read": true,
        "emotion": "sad",
      },
      "audio_setting": {
        "sample_rate": 32000,
        "bitrate": 128000,
        "format": "mp3",
      }
    };
  }

  /// 构建豆包（火山引擎单向流式语音合成）请求体
  /// 参考文档：POST /api/v3/tts/unidirectional
  Map<String, dynamic> _buildDoubaoRequestBody(String text) {
    return {
      "req_params": {
        "text": text,
        // 使用配置的音色；未配置时使用默认中文音色
        "speaker": _currentTtsConfig!.voiceId ?? 'zh_female_cancan_mars_bigtts',
        "audio_params": {
          "format": "mp3",
          "sample_rate": 24000,
        },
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
      await for (final line in streamed.stream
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
      return completer.future;
    }
  }

  /// 获取当前TTS配置
  ApiConfig? get currentTtsConfig => _currentTtsConfig;

  /// 停止播放
  Future<void> stop() async {
    isPlaying.value = false;
    await _audioPlayer.stop();
  }

  /// 释放资源
  Future<void> dispose() async {
    await _audioPlayer.dispose();
  }
}