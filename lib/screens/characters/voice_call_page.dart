import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../models/chat_message.dart';
import '../../screens/characters/c_chat_controller.dart';
import '../../services/message_parser.dart';
import '../../services/tos_service.dart';
import '../../services/voice_service.dart';

/// AI 语音通话页。
///
/// 循环通话流程：
///   聆听（录音 + 简单能量 VAD 区分人声/噪声）→ 说够一句或 20s 上限后停止
///   → 上传 TOS 并以 input_audio 发给 AI（需要语音白名单模型，由调用方校验）
///   → AI 回复由 VoiceService 朗读（期间不录音）→ 播完回到聆听。
///
/// VAD 说明：基于分贝门限 + 底噪自适应的粗粒度人声检测（可滤除安静环境的
/// 背景声与短暂噪声；重噪音场景需后续升级更精细模型）。
class VoiceCallPage extends StatefulWidget {
  final CharacterChatController controller;
  final String characterName;
  final String modelName;

  const VoiceCallPage({
    super.key,
    required this.controller,
    required this.characterName,
    required this.modelName,
  });

  @override
  State<VoiceCallPage> createState() => _VoiceCallPageState();
}

enum _Stage { listening, thinking, speaking }

class _VoiceCallPageState extends State<VoiceCallPage> {
  final AudioRecorder _recorder = AudioRecorder();
  final ValueNotifier<double> _level = ValueNotifier<double>(0); // 归一化音量 0..1

  _Stage _stage = _Stage.listening;
  String? _aiText; // AI 当前朗读内容（摘要）
  String? _lastError;
  bool _hangUp = false;
  bool _micGranted = false;

  // 通话总时长（UI 展示）
  Timer? _clockTimer;
  int _callSeconds = 0;

  // 录音状态
  bool _recording = false;
  String? _recPath;
  Stopwatch? _recWatch;
  Timer? _vadTimer;
  bool _vadBusy = false;
  // 每次聆听周期新建 Completer；复用一个已完成的会导致立刻返回上一句
  // 已删除的旧文件路径（表现为“一直上传失败”）。
  Completer<String?>? _phraseCompleter;
  bool _phrasePending = false;

  // VAD 状态
  bool _speaking = false;
  int _speechTicks = 0;
  int _silenceTicks = 0;
  double _floorDb = -55; // 底噪基线（自适应）
  int _phraseStartMs = 0;

  // 参数
  static const int _maxPhraseMs = 20000; // 单句最长 20s
  static const int _idleRotateMs = 30000; // 一直无有效语音时轮换录音文件
  static const int _minPhraseMs = 600; // 小于该时长当作噪声丢弃
  static const double _speechOnDb = -40.0; // 语音绝对下限

  @override
  void initState() {
    super.initState();
    // 通话计时
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _callSeconds++);
    });
    _init();
  }

  Future<void> _init() async {
    final ok = await _recorder.hasPermission();
    if (!mounted) return;
    if (!ok) {
      _setError('未获得麦克风权限，无法通话');
      return;
    }
    _micGranted = true;
    await VoiceService().initialize();
    if (!mounted || _hangUp) return;
    // 进入通话循环（全程阻塞直至挂断）
    _runLoop();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _vadTimer?.cancel();
    _recorder.dispose().catchError((_) {});
    _level.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // 通话主循环
  // ---------------------------------------------------------------------------

  Future<void> _runLoop() async {
    while (mounted && !_hangUp && _micGranted) {
      // A. 聆听一句（自动 VAD 或 20s 上限）
      _setStage(_Stage.listening);
      _lastError = null;
      final path = await _listenForPhrase();
      if (!mounted || _hangUp) break;
      if (path == null) {
        // 采集异常：稍等重试聆听
        await Future<void>.delayed(const Duration(milliseconds: 600));
        continue;
      }

      // B. 上传并请 AI 回复（期间不录音）
      _setStage(_Stage.thinking);
      String url;
      try {
        url = await TosService.uploadFileAndGetUrl(path);
        if (url.isEmpty) throw Exception('上传未返回地址');
      } catch (e) {
        debugPrint('通话语音上传失败: $e');
        _deleteAsync(path);
        _setError('上传失败，请重试');
        await Future<void>.delayed(const Duration(seconds: 1));
        continue;
      } finally {
        _deleteAsync(path);
      }

      final beforeIds = <int>{
        for (final m in widget.controller.messages)
          if (m.role == 'assistant') m.id,
      };
      final contentList = <Map<String, dynamic>>[
        {
          'type': 'input_audio',
          'input_audio': {'url': url, 'format': 'm4a'},
        },
      ];
      try {
        await widget.controller.sendImageMessage(contentList);
      } catch (e) {
        debugPrint('通话发送失败: $e');
        _setError('AI 回复失败，请稍候');
        await Future<void>.delayed(const Duration(seconds: 1));
        continue;
      }

      // C. 找出本次新增的助手回复并朗读（期间不录音）
      ChatMessage? reply;
      for (final m in widget.controller.messages) {
        if (m.role == 'assistant' && !beforeIds.contains(m.id)) {
          reply = m;
        }
      }
      String text = reply == null ? '' : MessageParser.getDisplayContent(reply);
      text = text
          .replaceAll(RegExp(r'<thinking>[\s\S]*?</thinking>'), '')
          .trim();
      if (text.isEmpty) {
        // 可能是纯工具调用等，直接回到聆听
        await Future<void>.delayed(const Duration(milliseconds: 400));
        continue;
      }
      _setStage(_Stage.speaking, aiText: text);
      try {
        await _speakAndWait(text, reply!.id);
      } catch (e) {
        debugPrint('通话朗读失败: $e');
        _setError('朗读失败：${e.toString()}');
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      // D. 播完回到聆听（循环）
    }
  }

  /// 播放并等待真正播完（isPlaying 回 false 后额外确保已开始）
  Future<void> _speakAndWait(String text, int msgId) async {
    await VoiceService().textToSpeech(text, msgId);
    final sw = Stopwatch()..start();
    while (mounted && !_hangUp) {
      if (!VoiceService().isPlaying.value) {
        if (sw.elapsedMilliseconds < 400) {
          await Future<void>.delayed(const Duration(milliseconds: 80));
          continue;
        }
        break;
      }
      if (sw.elapsedMilliseconds > 180000) break; // 保险：3 分钟
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    // 若仍在播（异常），主动停掉
    if (VoiceService().isPlaying.value) {
      await VoiceService().stop();
    }
  }

  // ---------------------------------------------------------------------------
  // 聆听 / VAD
  // ---------------------------------------------------------------------------

  /// 开启一次录音，等待说够一句后返回音频文件路径；
  /// 无有效人声时内部自动轮换录音文件；异常/挂断返回 null。
  Future<String?> _listenForPhrase() async {
    if (_hangUp || !mounted) return null;
    try {
      await _startRecord();
    } catch (e) {
      debugPrint('开启录音失败: $e');
      return null;
    }
    // 每个聆听周期必须新建 Completer，否则会立刻返回上一轮已删除的旧文件
    _phraseCompleter = Completer<String?>();
    _phrasePending = true;
    final path = await _phraseCompleter!.future;
    _phrasePending = false;
    return path;
  }

  Future<void> _startRecord() async {
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}${Platform.pathSeparator}'
        'call_${DateTime.now().microsecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 64000,
        sampleRate: 44100,
        numChannels: 1,
      ),
      path: path,
    );
    _recPath = path;
    _recording = true;
    _recWatch = Stopwatch()..start();
    // 重置 VAD 状态
    _speaking = false;
    _speechTicks = 0;
    _silenceTicks = 0;
    _floorDb = -55;
    _level.value = 0;
    _vadTimer?.cancel();
    _vadTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!_recording || _hangUp) return;
      if (_vadBusy) return;
      _vadBusy = true;
      _onVadTick().whenComplete(() => _vadBusy = false);
    });
  }

  Future<void> _onVadTick() async {
    double db = -70;
    try {
      final amp = await _recorder.getAmplitude();
      db = amp.current.isFinite ? amp.current : -70;
    } catch (_) {}
    if (!mounted) return;
    _level.value = ((db + 65) / 65).clamp(0.0, 1.0);

    final elapsedMs = _recWatch?.elapsedMilliseconds ?? 0;
    if (!_speaking) {
      // 底噪自适应：低时下探，平时缓慢上浮（跟随环境底噪）
      if (db < _floorDb) {
        _floorDb = db;
      } else {
        _floorDb += (db - _floorDb) * 0.02;
      }
      _floorDb = _floorDb.clamp(-75.0, -30.0);
      final thr = math.max(-42.0, _floorDb + 8.0);
      if (db > thr && db > _speechOnDb) {
        _speechTicks++;
        if (_speechTicks >= 3) {
          _speaking = true;
          _speechTicks = 0;
          _silenceTicks = 0;
          _phraseStartMs = elapsedMs;
        }
      } else {
        _speechTicks = 0;
      }
      // 一直没人说话：轮换文件避免无限增长
      if (elapsedMs >= _idleRotateMs) {
        await _rotateQuietRecord();
      }
      return;
    }

    // 说话中
    final phraseMs = elapsedMs - _phraseStartMs;
    final thr = math.max(-42.0, _floorDb + 8.0);
    if (db < thr) {
      _silenceTicks++;
    } else {
      _silenceTicks = 0;
    }
    // 静音持续约 0.8s 视为说完了；或到 20s 上限强制结束
    if (_silenceTicks >= 8 || phraseMs >= _maxPhraseMs) {
      await _finishPhrase(phraseMs);
    }
  }

  /// 无有效人声时的安静轮换：丢弃当前文件重新录
  Future<void> _rotateQuietRecord() async {
    try {
      final path = await _recorder.stop();
      _recording = false;
      if (path != null) _deleteAsync(path);
    } catch (_) {}
    if (!_hangUp && mounted) {
      try {
        await _startRecord();
      } catch (e) {
        debugPrint('轮换录音失败: $e');
      }
    }
  }

  /// 一句话说完：太短当噪声丢弃重录；否则停止并完成聆听等待
  Future<void> _finishPhrase(int phraseMs) async {
    if (phraseMs < _minPhraseMs) {
      // 短促噪声：丢弃本段继续聆听
      await _rotateQuietRecord();
      return;
    }
    _vadTimer?.cancel();
    _vadTimer = null;
    String? path;
    try {
      path = await _recorder.stop();
    } catch (e) {
      debugPrint('结束录音失败: $e');
    }
    _recording = false;
    _recPath = null;
    _level.value = 0;
    if (!_phrasePending) return;
    final c = _phraseCompleter;
    if (c != null && !c.isCompleted) {
      c.complete(path);
    }
  }

  // ---------------------------------------------------------------------------
  // 工具
  // ---------------------------------------------------------------------------

  void _setStage(_Stage s, {String? aiText}) {
    if (!mounted) return;
    setState(() {
      _stage = s;
      if (aiText != null) _aiText = aiText;
      if (s == _Stage.listening) _aiText = null;
    });
  }

  void _setError(String msg) {
    if (!mounted) return;
    setState(() => _lastError = msg);
  }

  void _deleteAsync(String path) {
    try {
      final f = File(path);
      unawaited(() async {
        try {
          if (await f.exists()) await f.delete();
        } catch (_) {}
      }());
    } catch (_) {}
  }

  Future<void> _endCall() async {
    if (_hangUp) return;
    _hangUp = true;
    _vadTimer?.cancel();
    _clockTimer?.cancel();
    await VoiceService().stop().catchError((_) {});
    try {
      if (_recording) {
        await _recorder.cancel();
        _recording = false;
      }
    } catch (_) {}
    if (_recPath != null) _deleteAsync(_recPath!);
    final c = _phraseCompleter;
    if (_phrasePending && c != null && !c.isCompleted) {
      c.complete(null);
    }
    if (mounted) Navigator.of(context).pop();
  }

  String _fmtClock(int s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  String get _stageHint {
    switch (_stage) {
      case _Stage.listening:
        return '正在聆听…请说话';
      case _Stage.thinking:
        return '正在思考…';
      case _Stage.speaking:
        return 'AI 回复中…';
    }
  }

  IconData get _stageIcon {
    switch (_stage) {
      case _Stage.listening:
        return Icons.graphic_eq;
      case _Stage.thinking:
        return Icons.psychology_alt_outlined;
      case _Stage.speaking:
        return Icons.volume_up;
    }
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _endCall();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF102027),
        body: SafeArea(
          child: Column(
            children: [
              // 顶部：标题 + 挂断信息
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white70),
                      onPressed: _endCall,
                    ),
                    const Spacer(),
                    const Text('AI 语音通话',
                        style: TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(width: 56),
                  ],
                ),
              ),
              const Spacer(),
              // 头像 / 名称
              CircleAvatar(
                radius: 44,
                backgroundColor: primary,
                child: Text(
                  widget.characterName.isEmpty
                      ? 'AI'
                      : String.fromCharCode(
                          widget.characterName.runes.first),
                  style: const TextStyle(fontSize: 30, color: Colors.white),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.characterName,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                widget.modelName,
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
              const SizedBox(height: 20),
              // 状态
              ValueListenableBuilder<double>(
                valueListenable: _level,
                builder: (context, lv, _) {
                  return Container(
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 60),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: _stage == _Stage.listening ? lv : 0,
                        minHeight: 6,
                        backgroundColor: Colors.white24,
                        valueColor:
                            const AlwaysStoppedAnimation<Color>(Color(0xFF4FC3F7)),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_stageIcon, color: Colors.white70, size: 18),
                  const SizedBox(width: 8),
                  Text(_stageHint,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 15)),
                ],
              ),
              const SizedBox(height: 8),
              // AI 正在说的话（截断展示）
              if (_stage == _Stage.speaking && _aiText != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    _aiText!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 13,
                        fontStyle: FontStyle.italic),
                  ),
                ),
              if (_lastError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    _lastError!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.orange.shade200, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                '通话时长 ${_fmtClock(_callSeconds)}',
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
              const Spacer(),
              // 挂断按钮
              Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: Material(
                  color: Colors.redAccent,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: _endCall,
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      child: const Icon(Icons.call_end,
                          color: Colors.white, size: 32),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
