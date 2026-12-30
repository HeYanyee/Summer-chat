import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_live2d/flutter_live2d.dart';
import 'package:path_provider/path_provider.dart';
import '../../services/voice_service.dart';
import '../../services/lip_sync/lip_sync_mouth_mapper.dart';
import '../../services/lip_sync/lip_sync_types.dart';
import '../../utils/constants.dart';
import 'live2d_touch_regions.dart';

typedef Live2DRegionGestureCallback =
    Future<void> Function(Live2DRegion region, bool isStroke);

// 完整保留模型定义结构 - 只保留Rafael
class _ModelDef {
  final String id;
  final String label;
  final String assetFolder;
  final String modelFile;
  final List<_Motion> motions;
  final int expressionCount;

  const _ModelDef({
    required this.id,
    required this.label,
    required this.assetFolder,
    required this.modelFile,
    required this.motions,
    required this.expressionCount,
  });
}

class _Motion {
  final String group;
  final int index;
  final String label;
  const _Motion(this.group, this.index, this.label);
}

// 模型定义
const List<_ModelDef> _models = [
  _ModelDef(
    id: 'rafael',
    label: 'Rafael',
    assetFolder: 'assets/models/Rafael/',
    modelFile: 'Rafael.model3.json',
    // 读入模型的动作列表：第一个文件作为 idle 动作（默认循环播放）
    motions: [_Motion('Idle', 0, 'Idle'), _Motion('Talk', 0, 'Talk')],
    expressionCount: 0,
  ),
];

/// flutter_live2d 插件仅支持 Android / iOS
bool get _isLive2dSupported => Platform.isAndroid || Platform.isIOS;

/// Live2D 悬浮层
///
/// 背景透明，悬浮于 HomePage 之上：
/// - Live2D 模型默认占满整个窗口
/// - 单指点击/滑动：原生触摸视线跟随（插件端 SetDragging 驱动头部/眼球）
/// - 双指滑动：缩放模型大小、拖动模型位置
/// - 「显示/隐藏模型」按钮位于右下角音乐按钮正上侧
/// - 音乐按钮与音乐面板浮在悬浮层之上，始终可用
class Live2DOverlay extends StatefulWidget {
  /// 是否隐藏右下角「显示/隐藏模型」按钮
  /// （陪伴页展开对话时由 HomePage 置为 true，避免与气泡区重叠）
  final bool buttonsHidden;

  /// 点击 / 同区域滑动 Live2D 人物部位时回调。
  final Live2DRegionGestureCallback? onRegionGesture;

  const Live2DOverlay({
    super.key,
    this.buttonsHidden = false,
    this.onRegionGesture,
  });

  @override
  State<Live2DOverlay> createState() => _Live2DOverlayState();
}

class _Live2DOverlayState extends State<Live2DOverlay> {
  late final Live2DViewController _controller = Live2DViewController();

  /// 模型显示/隐藏状态（默认隐藏，弱化启动等待；首次手动显示时才加载）
  bool _modelVisible = false;

  /// 是否处于"等待 GL / 加载模型"状态（用于禁用显示按钮）
  bool get _isLoading => _modelVisible && !_controller.value.isLoaded;

  /// 模型在悬浮层中的位置与尺寸（默认占满窗口，可双指调整）
  Offset _modelPosition = Offset.zero;
  Size _modelSize = Size.zero;

  /// 模型最小尺寸
  static const double _minWidth = 120;
  static const double _minHeight = 180;

  // ---- 双指手势状态（Listener 原始指针，不参与 Flutter 手势竞技场）----
  /// 当前按下的指针（pointer id -> 位置）。仅跟踪 ≥2 指时的缩放/拖动；
  /// 单指触摸完全交给平台视图的原生视线跟随。
  final Map<int, Offset> _pointers = {};

  /// 双指手势起始时的两指距离
  double? _pinchStartDist;

  /// 双指手势起始时的模型尺寸
  Size _pinchStartSize = Size.zero;

  /// 上一次双指焦点位置（用于计算拖动位移）
  Offset? _lastFocal;

  // ---- 部位点击/滑动识别 ----
  final Live2DRegionTouchTracker _regionTouchTracker =
      Live2DRegionTouchTracker();

  /// 最近一次触发部位动作的时间，用于节流，避免连续点击刷消息。
  DateTime? _lastRegionGestureAt;

  static const Duration _regionGestureCooldown = Duration(milliseconds: 800);

  // ---- 对口型（Lip Sync）----
  /// 周期性检查 TTS 播放状态并切换说话/待机动作的定时器
  Timer? _lipSyncTimer;

  /// 说话动作（Talk）是否正在播放
  bool _talkMotionActive = false;

  /// 最近一次启动/重启 Talk 动作的时间（毫秒时间戳）
  int _talkStartedAtMs = 0;

  /// Talk 动作时长约 8s，但插件对 motion3.json 的 Loop 支持被禁用
  /// （CubismMotion::Create 中 _isLoop 赋值被注释），动作播完会由
  /// 原生自动重启 Idle。因此长语音期间每隔约 5s 重新触发一次 Talk，
  /// 重置 8s 计时，确保说话期间嘴巴持续开合。
  static const int _talkRestartIntervalMs = 5000;

  // ---- 实时元音口型 ----
  bool _manualLipSyncActive = false;
  LipSyncPlaybackData? _activeLipSyncData;
  LipSyncMouthMapper? _mouthMapper;
  final Map<String, double> _smoothedMouth = {};
  bool _sendingMouthFrame = false;

  @override
  void initState() {
    super.initState();
    // 不再自动加载模型：默认隐藏，由「显示/隐藏模型」按钮在首次显示时懒加载
    // 临时诊断：监听控制器状态变化
    _controller.addListener(_onControllerChanged);
    // 对口型：20ms ticker。有元音时间线时逐帧覆盖口型参数；否则回退 Talk 动作。
    _lipSyncTimer = Timer.periodic(
      const Duration(milliseconds: 20),
      (_) => _lipSyncTick(),
    );
  }

  /// 临时诊断：打印控制器生命周期/加载状态变化
  void _onControllerChanged() {
    final s = _controller.value;
    debugPrint(
      'L2D: lifecycle=${s.lifecycle} isLoading=${s.isLoadingModel} '
      'isLoaded=${s.isLoaded} err=${s.lastError?.code}',
    );
    VoiceService().lipSyncRequested = _modelVisible && s.isLoaded;
  }

  @override
  void dispose() {
    VoiceService().lipSyncRequested = false;
    _lipSyncTimer?.cancel();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 1)),
    );
  }

  // ===================== 对口型（Lip Sync） =====================

  bool get _activeRealtimeMouth => _modelVisible && _controller.value.isLoaded;

  void _resetMouthOverrideState({required bool clearOverrides}) {
    _manualLipSyncActive = false;
    _activeLipSyncData = null;
    _mouthMapper = null;
    _smoothedMouth.clear();
    if (clearOverrides) {
      unawaited(_clearMouthOverrides());
    }
  }

  Future<void> _clearMouthOverrides() async {
    if (!_controller.value.isAttached || !_controller.value.isLoaded) return;
    try {
      await _controller.clearParameterOverrides();
    } catch (e) {
      // 页面/视图退出或尚未完成挂载时不再是错误，静默忽略即可。
      debugPrint('L2D: 清除口型覆盖失败: $e');
    }
  }

  Future<void> _pushMouthFrame(Map<String, double> parameters) async {
    if (_sendingMouthFrame) return;
    _sendingMouthFrame = true;
    try {
      await _controller.setParameterOverrides(parameters);
    } catch (e) {
      debugPrint('L2D: 实时口型参数写入失败: $e');
    } finally {
      _sendingMouthFrame = false;
    }
  }

  /// 用 VoiceService 发布的逐帧元音时间线驱动口型参数。
  void _driveRealtimeMouth(VoiceService voice, LipSyncPlaybackData data) {
    if (!identical(_activeLipSyncData, data)) {
      _activeLipSyncData = data;
      _mouthMapper = LipSyncMouthMapper(data.frames);
      _smoothedMouth
        ..clear()
        ..addAll(_mouthMapper!.parametersForFrame(null));
      if (_talkMotionActive) {
        _talkMotionActive = false;
        _controller.startMotion(group: 'Idle', index: 0, priority: 3).ignore();
      }
      debugPrint('L2D: lip-sync -> realtime vowels');
    }

    _manualLipSyncActive = true;
    final mapper = _mouthMapper!;
    final index = mapper.frameIndexAt(voice.playbackPosition);
    final frame = index == null ? null : data.frames[index];
    final target = mapper.parametersForFrame(frame);
    for (final entry in target.entries) {
      final previous = _smoothedMouth[entry.key] ?? entry.value;
      _smoothedMouth[entry.key] = previous + (entry.value - previous) * 0.45;
    }
    unawaited(_pushMouthFrame(Map<String, double>.of(_smoothedMouth)));
  }

  /// 周期性回调：
  /// - Live2D 可见且 TTS 提供了元音时间线时：逐帧覆盖
  ///   ParamMouthOpenY / ParamA/I/U/E/O；
  /// - 否则回退旧方案：TTS 播放期间播放 Talk 动作并停止后切回 Idle。
  void _lipSyncTick() {
    final voice = VoiceService();
    final active = _activeRealtimeMouth;
    voice.lipSyncRequested = active;
    if (!active) {
      if (_manualLipSyncActive || _activeLipSyncData != null) {
        _resetMouthOverrideState(clearOverrides: true);
      }
      return;
    }

    final data = voice.lipSyncPlayback.value;
    if (voice.isPlaying.value && data != null && data.frames.isNotEmpty) {
      _driveRealtimeMouth(voice, data);
      return;
    }
    if (_manualLipSyncActive || _activeLipSyncData != null) {
      _resetMouthOverrideState(clearOverrides: true);
    }

    final speaking = voice.isPlaying.value;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (speaking) {
      if (!_talkMotionActive) {
        // 开始说话：播放 Talk 动作（force 打断 Idle）
        _talkMotionActive = true;
        _talkStartedAtMs = now;
        debugPrint('L2D: lip-sync -> Talk');
        _controller.startMotion(group: 'Talk', index: 0, priority: 3).ignore();
      } else if (now - _talkStartedAtMs > _talkRestartIntervalMs) {
        // 长语音：Talk 动作即将播完（原生 Loop 失效会触发自动回 Idle），
        // 周期性重新触发以保持嘴型持续开合
        _talkStartedAtMs = now;
        debugPrint('L2D: lip-sync -> Talk(restart)');
        _controller.startMotion(group: 'Talk', index: 0, priority: 3).ignore();
      }
    } else if (_talkMotionActive) {
      // 停止说话：切回 Idle
      _talkMotionActive = false;
      debugPrint('L2D: lip-sync -> Idle');
      _controller.startMotion(group: 'Idle', index: 0, priority: 3).ignore();
    }
  }

  /// 插件把 assets 模型解压到缓存目录并以 `.ready` 标记跳过重复解压。
  /// 旧版本缓存里没有 Talk 动作，会导致 startMotion('Talk') 静默失败
  /// （原生 GetMotionCount('Talk') == 0 直接 return）。
  /// 每次启动首次加载模型前清除该缓存，确保使用最新模型资源。
  bool _modelCacheCleared = false;

  Future<void> _clearModelCache() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final cacheDir = Directory('${tempDir.path}/flutter_live2d_models');
      if (cacheDir.existsSync()) {
        await cacheDir.delete(recursive: true);
        debugPrint('L2D: 已清除模型缓存目录');
      }
    } catch (e) {
      debugPrint('L2D: 清除模型缓存失败: $e');
    }
  }

  Future<void> _loadModel() async {
    final c = _controller;
    debugPrint(
      'L2D: _loadModel start, attached=${c.value.isAttached} '
      'loaded=${c.value.isLoaded} isLoading=${c.value.isLoadingModel}',
    );
    if (c.value.isLoadingModel) return;
    try {
      // 确保先等待GL表面就绪
      await c.whenAttached;
      debugPrint('L2D: whenAttached done, lifecycle=${c.value.lifecycle}');

      // attach 只代表平台视图已创建，TextureView 的 GL surface 可能尚未完全就绪；
      // 立即 loadModel 会因纹理/offscreen buffer 分配失败返回 LOAD_FAILED。
      // 先短暂等待 surface 就绪。
      await Future.delayed(const Duration(milliseconds: 400));

      // 首次加载前清除插件模型缓存（见 _clearModelCache 注释）
      if (!_modelCacheCleared) {
        await _clearModelCache();
        _modelCacheCleared = true;
      }

      bool ok = await c.loadModel(
        modelDir: _models.first.assetFolder,
        modelFileName: _models.first.modelFile,
      );

      // 若原生加载失败（可能 surface 仍在初始化），稍后重试几次
      var attempt = 0;
      while (!ok && attempt < 3) {
        attempt++;
        await Future.delayed(const Duration(milliseconds: 600));
        if (!mounted || !_modelVisible) return;
        debugPrint('L2D: retry loadModel #$attempt');
        ok = await c.loadModel(
          modelDir: _models.first.assetFolder,
          modelFileName: _models.first.modelFile,
        );
      }
      debugPrint(
        'L2D: loadModel done, ok=$ok, isLoaded=${c.value.isLoaded} '
        'err=${c.value.lastError?.code}',
      );

      if (!ok) {
        final err = c.value.lastError;
        if (mounted) {
          _showMessage('模型加载失败: ${err?.message ?? '未知错误'}');
        }
        return;
      }

      // 播放 idle 动作（原生端也会在动作结束后自动循环重播 Idle 组）
      final idle = _models.first.motions.isNotEmpty
          ? _models.first.motions.first
          : null;
      if (idle != null) {
        await c.startMotion(group: idle.group, index: idle.index, priority: 1);
      }
      if (mounted) {
        _showMessage('Live2D 模型加载成功');
      }
    } on Live2DException catch (e) {
      debugPrint('L2D: Live2DException ${e.code}: ${e.message}');
      if (mounted) {
        _showMessage('${e.code}: ${e.message}');
      }
    } catch (e) {
      debugPrint('L2D: error $e');
      if (mounted) {
        _showMessage('$e');
      }
    }
  }

  /// 显示/隐藏模型（首次显示时懒加载模型）
  void _toggleVisible() {
    if (!_isLive2dSupported) {
      _showMessage('当前平台不支持 Live2D（仅支持 Android / iOS）');
      return;
    }
    if (_isLoading) return; // GL/模型加载期间禁用切换

    _regionTouchTracker.cancel();
    setState(() => _modelVisible = !_modelVisible);
    VoiceService().lipSyncRequested =
        _modelVisible && _controller.value.isLoaded;
    if (!_modelVisible) {
      _resetMouthOverrideState(clearOverrides: true);
    }

    // 显示时若模型尚未加载（首次显示），触发加载。
    // Live2DView 常驻挂载，attach 已完成，whenAttached 可直接通过；
    // _loadModel 内部会等待 GL surface 就绪并在失败时重试。
    if (_modelVisible && !_controller.value.isLoaded) {
      _loadModel();
    }
  }

  // ===================== 双指手势 + 部位点击/滑动 =====================

  bool get _canHandleRegionGesture =>
      widget.onRegionGesture != null &&
      _modelVisible &&
      _controller.value.isLoaded;

  void _dispatchRegionGesture(Live2DRegionGesture gesture) {
    final callback = widget.onRegionGesture;
    if (callback == null) return;
    final now = DateTime.now();
    final last = _lastRegionGestureAt;
    if (last != null && now.difference(last) < _regionGestureCooldown) {
      return;
    }
    _lastRegionGestureAt = now;
    // 回调内部负责异常处理。
    unawaited(callback(gesture.region, gesture.isStroke));
  }

  void _onPointerDown(PointerDownEvent event) {
    _pointers[event.pointer] = event.localPosition;
    if (_pointers.length == 1) {
      if (_canHandleRegionGesture) {
        _regionTouchTracker.begin(
          pointerId: event.pointer,
          localPosition: event.localPosition,
          viewSize: _modelSize,
        );
      } else {
        _regionTouchTracker.cancel();
      }
    } else {
      // 出现多指（缩放/拖动）时，这次触摸序列不再视为部位点击/滑动。
      _regionTouchTracker.invalidate();
    }

    if (_pointers.length == 2) {
      // 第二指落下，开始双指手势
      final pts = _pointers.values.toList();
      _pinchStartDist = (pts[0] - pts[1]).distance;
      _pinchStartSize = _modelSize;
      _lastFocal = (pts[0] + pts[1]) / 2;
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers[event.pointer] = event.localPosition;

    _regionTouchTracker.move(
      pointerId: event.pointer,
      localPosition: event.localPosition,
      viewSize: _modelSize,
    );

    if (_pointers.length < 2) return;

    // 双指：计算缩放与焦点位移
    final pts = _pointers.values.toList();
    final currentDist = (pts[0] - pts[1]).distance;
    final focal = (pts[0] + pts[1]) / 2;

    setState(() {
      final startDist = _pinchStartDist;
      if (startDist != null && startDist > 0) {
        final scale = currentDist / startDist;
        _modelSize = Size(
          (_pinchStartSize.width * scale).clamp(_minWidth, double.infinity),
          (_pinchStartSize.height * scale).clamp(_minHeight, double.infinity),
        );
      }
      final lastFocal = _lastFocal;
      if (lastFocal != null) {
        _modelPosition += (focal - lastFocal);
      }
      _lastFocal = focal;
    });
  }

  void _onPointerUp(PointerUpEvent event) {
    final wasExpanded = _pointers.length > 1;
    final gesture = _regionTouchTracker.end(
      pointerId: event.pointer,
      localPosition: event.localPosition,
      viewSize: _modelSize,
    );
    _pointers.remove(event.pointer);
    if (_pointers.length < 2) {
      _pinchStartDist = null;
      _lastFocal = null;
    }
    // 发生过双指触摸的序列，剩余手指抬起时也不触发部位手势。
    if (wasExpanded || _pointers.isNotEmpty) return;
    if (gesture != null && _canHandleRegionGesture) {
      _dispatchRegionGesture(gesture);
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    _regionTouchTracker.cancel();
    _pointers.remove(event.pointer);
    if (_pointers.length < 2) {
      _pinchStartDist = null;
      _lastFocal = null;
    }
  }

  // ===================== UI =====================

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context).size;

    // 首次构建时初始化模型为占满整个窗口
    if (_modelSize == Size.zero) {
      _modelSize = media;
    }

    // 与 home_page 右下角音乐按钮的位置参数保持一致
    const fabSize = 56.0; // FloatingActionButton 默认尺寸
    const spacing = 12.0;

    return Stack(
      children: [
        // ---- Live2D 模型（位置/大小可双指调整）----
        // 常驻挂载 Live2DView，用 Opacity + IgnorePointer 控制显隐：
        // - 隐藏时【不卸载】平台视图 → 不触发插件 _detach → 不会在 build 期间
        //   更新 controller 导致 "setState called when widget tree was locked"
        // - 显示/隐藏瞬间切换，模型保持已加载状态（无需重载）
        // - 懒加载保留：启动只创建 GL surface，首次显示时才 loadModel
        Positioned(
          left: _modelPosition.dx,
          top: _modelPosition.dy,
          width: _modelSize.width,
          height: _modelSize.height,
          child: IgnorePointer(
            ignoring: !_modelVisible,
            child: Opacity(
              opacity: _modelVisible ? 1 : 0,
              child: _isLive2dSupported
                  ? Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: _onPointerDown,
                      onPointerMove: _onPointerMove,
                      onPointerUp: _onPointerUp,
                      onPointerCancel: _onPointerCancel,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Live2DView(controller: _controller),
                          // 加载中转圈：模型挂载后、加载完成前显示
                          ValueListenableBuilder<Live2DViewState>(
                            valueListenable: _controller,
                            builder: (_, state, _) {
                              if (state.lastError != null) {
                                return Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '[${state.lastError!.code}] ${state.lastError!.message}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                );
                              }
                              if (!state.isLoaded) {
                                return Center(
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: const BoxDecoration(
                                      color: Colors.black45,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const SizedBox(
                                      width: 28,
                                      height: 28,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 3,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ],
                      ),
                    )
                  : Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black45,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Live2D 仅支持 Android / iOS',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ),
            ),
          ),
        ),

        // ---- 模型状态指示（临时诊断用）----
        // if (_isLive2dSupported)
        //   Positioned(
        //     left: 8,
        //     right: 8,
        //     bottom: media.height * 0.15 + fabSize + spacing + 40,
        //     child: ValueListenableBuilder<Live2DViewState>(
        //       valueListenable: _controller,
        //       builder: (_, state, __) {
        //         String status;
        //         if (!_modelVisible) {
        //           status = '模型已隐藏';
        //         } else if (state.isLoadingModel) {
        //           status = '模型加载中...';
        //         } else if (state.lastError != null) {
        //           status = '[${state.lastError!.code}] ${state.lastError!.message}';
        //         } else if (state.isLoaded) {
        //           status = '✅ Rafael 已加载';
        //         } else {
        //           status = '等待GL表面...';
        //         }
        //         return Align(
        //           alignment: Alignment.bottomCenter,
        //           child: Container(
        //             padding: const EdgeInsets.symmetric(
        //               horizontal: 12,
        //               vertical: 6,
        //             ),
        //             decoration: BoxDecoration(
        //               color: Colors.black54,
        //               borderRadius: BorderRadius.circular(8),
        //             ),
        //             child: Text(
        //               status,
        //               style: const TextStyle(color: Colors.white, fontSize: 12),
        //               textAlign: TextAlign.center,
        //             ),
        //           ),
        //         );
        //       },
        //     ),
        //   ),

        // ---- 「显示/隐藏模型」按钮：固定右下角、音乐按钮正上侧 ----
        // 底部偏移与 HomePage 音乐按钮一致（AppDimens.companionButtonsInset +
        // 底部安全区），不随聊天栏高度漂移；
        // GL 表面/模型加载完成前禁用按钮（防止加载中重复点击导致卸载竞态）；
        // 陪伴页展开对话时隐藏（buttonsHidden），收起后恢复
        if (!widget.buttonsHidden)
          Positioned(
            right: 12,
            bottom:
                AppDimens.companionButtonsInset +
                MediaQuery.of(context).padding.bottom +
                fabSize +
                spacing,
            child: ValueListenableBuilder<Live2DViewState>(
              valueListenable: _controller,
              builder: (_, state, _) {
                final loading = _modelVisible && !state.isLoaded;
                return Material(
                  color: Colors.white.withValues(alpha: 0.9),
                  shape: const CircleBorder(),
                  elevation: 3,
                  child: IconButton(
                    tooltip: loading
                        ? '模型加载中...'
                        : (_modelVisible ? '隐藏模型' : '显示模型'),
                    icon: loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _modelVisible
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: _modelVisible ? Colors.black87 : Colors.grey,
                          ),
                    onPressed: loading ? null : _toggleVisible,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
