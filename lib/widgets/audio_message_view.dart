import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../services/voice_audio_cache.dart';

/// 微信风格的语音消息条：点击播放 / 再点暂停，完成后可再次点击重播。
///
/// 优先使用本地缓存文件（发送时会同步落一份，链接过期也能重播）；
/// 缓存未命中时首次点击从链接下载后播放，失败回退直连 UrlSource。
class AudioMessageView extends StatefulWidget {
  /// 语音链接（TOS 预签名 URL）
  final String url;

  /// 发送端记录的时长（毫秒）；历史消息无此字段时为 null，会从音频元数据读取
  final int? durationMs;

  /// 图标/进度条颜色（与气泡文字色一致；如用户气泡传白色）
  final Color foreground;

  const AudioMessageView({
    super.key,
    required this.url,
    this.durationMs,
    this.foreground = Colors.white,
  });

  @override
  State<AudioMessageView> createState() => _AudioMessageViewState();
}

class _AudioMessageViewState extends State<AudioMessageView> {
  final AudioPlayer _player = AudioPlayer();
  bool _playing = false;
  bool _busy = false; // 正在准备/下载
  bool _finished = false; // 本次已完整播完
  Duration _position = Duration.zero;
  Duration? _duration;

  StreamSubscription<void>? _completeSub;
  StreamSubscription<void>? _positionSub;
  StreamSubscription<Duration>? _durationSub;

  int get _durationMs =>
      _duration?.inMilliseconds ??
      widget.durationMs ??
      0;

  String get _durationText {
    final s = _durationMs ~/ 1000;
    final m = (s ~/ 60).toString();
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  @override
  void initState() {
    super.initState();
    // 无时长元数据时，加载后从音频读取真实时长
    _durationSub = _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
    _positionSub = _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _playing = false;
          _finished = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _completeSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_busy) return;

    // 播放中 → 暂停
    if (_playing) {
      await _player.pause();
      if (mounted) setState(() => _playing = false);
      return;
    }

    // 暂停中 → 继续
    if (_player.state == PlayerState.paused && !_finished) {
      await _player.resume();
      if (mounted) setState(() => _playing = true);
      return;
    }

    // 全新播放 / 播完重播
    _busy = true;
    if (mounted) setState(() {});
    try {
      await _player.stop();
      String? local = await VoiceAudioCache.ensureLocal(widget.url);
      if (local != null) {
        await _player.play(DeviceFileSource(local));
      } else {
        await _player.play(UrlSource(widget.url));
      }
      if (mounted) {
        setState(() {
          _position = Duration.zero;
          _finished = false;
          _playing = true;
        });
      }
    } catch (e) {
      debugPrint('语音播放失败: $e');
      if (mounted) {
        setState(() => _playing = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('语音播放失败，可能已过期')));
      }
    } finally {
      _busy = false;
      if (mounted) setState(() {});
    }
  }

  double get _progress {
    final total = _durationMs <= 0 ? 1 : _durationMs;
    var p = _position.inMilliseconds / total;
    if (_finished) p = 1;
    return p.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.foreground;
    // 进度条固定长度（不做随时长伸展）
    const desiredBarWidth = 120.0;

    // 播放/暂停按钮
    final playButton = GestureDetector(
      onTap: _busy ? null : _toggle,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: fg.withValues(alpha: 0.14),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: _busy
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(fg),
                  ),
                )
              : Icon(
                  _playing ? Icons.pause : Icons.play_arrow,
                  color: fg,
                  size: 26,
                ),
        ),
      ),
    );

    // 进度条（给定宽度）
    Widget track(double width) => Container(
          width: width,
          height: 6,
          decoration: BoxDecoration(
            color: fg.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Stack(
            children: [
              FractionallySizedBox(
                widthFactor: _progress,
                child: Container(
                  decoration: BoxDecoration(
                    color: fg.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ),
        );

    // 固定长度进度条（不占剩余空间，右侧紧贴时长文字）
    final trackBar = track(desiredBarWidth);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            playButton,
            const SizedBox(width: 10),
            trackBar,
            const SizedBox(width: 10),
            // 时长
            Text(
              _durationText,
              style: TextStyle(
                fontSize: 11,
                color: fg.withValues(alpha: 0.85),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
