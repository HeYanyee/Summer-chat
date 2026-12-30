import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../../services/face_service.dart';
import '../../services/robot_command_service.dart';
import '../../widgets/face_overlay.dart';

/// 机器人帧协议（main.c）：
///   每帧 JPEG 切成 ≤480B 的分块（CHUNK_SIZE=480），**每个分块都带 8 字节头**：
///   [0]=0xAA [1]=0x55 [2]=标志(0x01 帧首 | 0x02 帧末)
///   [3..5]=帧总长(24bit 大端) [6..7]=块序号(16bit 大端)
///   流结构：[hdr][data1][hdr][data2]... 帧率约 10fps。
///
/// 0xFFE1 通知在 RobotCommandService 中解复用（0x01 视频分块 / 0x02 应答），
/// 本页只消费其中的视频分块流。
class RobotCameraPage extends StatefulWidget {
  final BluetoothDevice device;

  /// 非空 = “注册人脸样本”模式：为指定档案采集多张样本（enrollProfileId 为档案 id）
  final String? enrollProfileId;

  const RobotCameraPage({
    super.key,
    required this.device,
    this.enrollProfileId,
  });

  @override
  State<RobotCameraPage> createState() => _RobotCameraPageState();
}

class _RobotCameraPageState extends State<RobotCameraPage> {
  StreamSubscription<Uint8List>? _videoSub;
  bool _videoOk = false; // 视频通道已就绪
  bool _cmdOk = false; // 固件支持 0xFFE2 命令通道
  String _status = '正在连接视频通道...';
  bool _starting = true;

  /// 机器人端单个分块的数据长度（main.c CHUNK_SIZE，末块可能更短）
  static const int _chunkSize = 480;

  // ---- JPEG 帧重组状态（块级流解析）----
  final List<int> _buf = [];
  bool _inFrame = false;
  int _frameTotal = 0; // 当前帧 JPEG 总长
  int _frameReceived = 0; // 已累积的 JPEG 字节
  List<int>? _frameData;

  Uint8List? _latestFrame;
  int _frameCount = 0;
  int _lastSecondFrames = 0;
  int _lastSecondMark = 0;
  int _fps = 0;

  // ---- 人脸识别（手机本地，仅 Android）----
  bool _faceOn = true; // 识别开关；注册模式恒为 true
  bool _analyzing = false;
  bool _facePending = false; // 分析期间来了新帧，完成后补跑一次
  List<FaceDetect> _faces = const <FaceDetect>[];
  int _faceFrameW = 0;
  int _faceFrameH = 0;
  bool _capturing = false; // 注册模式：正在采集样本

  bool get _enrollMode => widget.enrollProfileId != null;

  @override
  void initState() {
    super.initState();
    // 摄像头流每秒上千个 BLE 通知，插件默认 DEBUG 会对每个通知打两行日志刷屏；
    // 本页期间降为 warning（仅保留错误日志），离开页面时在 dispose 恢复。
    FlutterBluePlus.setLogLevel(LogLevel.warning);
    if (_enrollMode) _faceOn = true;
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _starting = true;
      _status = '正在连接视频通道...';
    });
    final svc = RobotCommandService.instance;
    try {
      // 连接/发现服务/订阅 0xFFE1 并解复用都由服务完成（引用计数可重入）
      final res = await svc.attach(widget.device);
      if (!mounted) return;
      if (!res.ok || !res.videoAvailable) {
        _fail(res.msg.isEmpty ? '视频通道不可用' : res.msg);
        return;
      }
      _videoSub = svc.videoChunks.listen((chunk) {
        if (mounted) _onChunk(chunk);
      });
      setState(() {
        _starting = false;
        _videoOk = true;
        _cmdOk = res.cmdAvailable;
        _status = res.cmdAvailable
            ? '视频已就绪 · 命令通道可用'
            : '视频已就绪 · 固件仅视频（无命令 0xFFE2）';
      });
      if (res.cmdAvailable) {
        // 新固件默认不推流：进入页面默认开启持续推流
        await svc.sendStartVideo();
      }
    } catch (e) {
      _fail('视频通道初始化失败: $e');
    }
  }

  void _fail(String msg) {
    debugPrint('摄像头管理: $msg');
    if (!mounted) return;
    setState(() {
      _starting = false;
      _status = msg;
    });
  }

  void _showTip(String msg, {bool err = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      duration: const Duration(seconds: 2),
      backgroundColor: err ? Colors.redAccent : null,
    ));
  }

  Future<void> _runCmd(
      Future<RobotSendResult> Function() act) async {
    final r = await act();
    _showTip(r.msg, err: !r.ok);
  }

  /// 视频画面上的命令快捷条
  Widget _buildCmdStrip() {
    final bg = const Color(0xCC000000);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _stripBtn(
            icon: Icons.play_circle_fill,
            color: Colors.greenAccent,
            tooltip: '开始持续推流',
            onTap: () => _runCmd(RobotCommandService.instance.sendStartVideo),
          ),
          _stripBtn(
            icon: Icons.stop_circle,
            color: Colors.redAccent,
            tooltip: '终止持续推流',
            onTap: () => _runCmd(RobotCommandService.instance.sendStopVideo),
          ),
          _stripBtn(
            icon: Icons.photo_camera,
            color: Colors.amber,
            tooltip: '获取一帧图像',
            onTap: () => _runCmd(RobotCommandService.instance.sendSnap),
          ),
        ],
      ),
    );
  }

  Widget _stripBtn({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, color: color, size: 24),
        ),
      ),
    );
  }

  /// 接收 BLE 分块并重组 JPEG 帧（块级流解析）。
  /// 协议：每个分块 = 8 字节头(AA 55 flag total24 seq16) + ≤480B 数据。
  /// 以 seq 计算块在帧内的字节偏移 seq*480 校验连续性；
  /// 仅从帧首块(flag&0x01 或 seq==0)开始累计，保证解码出的 JPEG 完整。
  void _onChunk(List<int> chunk) {
    _buf.addAll(chunk);
    int i = 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    try {
      while (_buf.length - i >= 8) {
        // 找帧头 AA 55（跳过垃圾字节直到重新同步）
        if (_buf[i] != 0xAA || _buf[i + 1] != 0x55) {
          i++;
          continue;
        }
        final flag = _buf[i + 2];
        // 帧总长（24bit 大端）与块序号（16bit 大端）
        final total = (_buf[i + 3] << 16) | (_buf[i + 4] << 8) | _buf[i + 5];
        final seq = (_buf[i + 6] << 8) | _buf[i + 7];
        // 非法帧长说明处于垃圾区，当作非帧头继续扫
        if (total <= 0 || total > 1024 * 1024) {
          i++;
          continue;
        }
        // 本块在帧内的起始字节偏移及数据长度
        final offset = seq * _chunkSize;
        if (offset >= total) {
          // 越界块：属于已结束/过期帧，丢弃当前半帧重新同步
          _dropFrame();
          i += 8;
          continue;
        }
        final blockLen =
            total - offset < _chunkSize ? total - offset : _chunkSize;
        // 数据区需整块（8 头 + 数据）完整才消费
        if (_buf.length - i < 8 + blockLen) break;

        final isFirst = (flag & 0x01) != 0;
        final isLast = (flag & 0x02) != 0;
        final dataStart = i + 8;

        if (_inFrame &&
            total == _frameTotal &&
            offset == _frameReceived) {
          // 当前帧的连续续块
          _frameData!.addAll(_buf.sublist(dataStart, dataStart + blockLen));
          _frameReceived += blockLen;
          i += 8 + blockLen;
        } else if (isFirst || seq == 0) {
          // 新帧首块：开新帧（此前若有半帧则作废）
          if (_inFrame) _dropFrame();
          _inFrame = true;
          _frameTotal = total;
          _frameReceived = offset + blockLen;
          _frameData = <int>[..._buf.sublist(dataStart, dataStart + blockLen)];
          i += 8 + blockLen;
        } else {
          // 帧中间丢块/从中间进入（缺开头，无法解码）→ 作废半帧并跳过本块
          if (_inFrame) _dropFrame();
          i += 8 + blockLen;
        }

        if (_inFrame && (isLast || _frameReceived >= _frameTotal)) {
          _completeFrame(now);
        }
      }
    } catch (e) {
      debugPrint('JPEG 帧解析异常: $e');
      _dropFrame();
    }
    if (i > 0) _buf.removeRange(0, i);
    // 防止异常时缓冲无限增长
    if (_buf.length > 8192) {
      _buf.clear();
      _dropFrame();
    }
  }

  /// 丢弃未完成的半帧，回到等待新帧状态
  void _dropFrame() {
    _inFrame = false;
    _frameTotal = 0;
    _frameReceived = 0;
    _frameData = null;
  }

  /// 整帧 JPEG 接收完毕：计数并刷新画面
  void _completeFrame(int nowMs) {
    final jpeg = _frameData;
    _dropFrame();
    if (jpeg == null || jpeg.isEmpty) return;
    _frameCount++;
    if (nowMs - _lastSecondMark >= 1000) {
      _fps = _lastSecondFrames;
      _lastSecondFrames = 0;
      _lastSecondMark = nowMs;
    }
    _lastSecondFrames++;
    if (mounted) {
      setState(() {
        _latestFrame = Uint8List.fromList(jpeg);
      });
    }
    _scheduleFaceAnalyze();
  }

  // ---------------------------------------------------------------------------
  // 人脸识别
  // ---------------------------------------------------------------------------

  /// 有新帧时触发一次识别（防重入；分析中来了新帧则结束后补跑一次）。
  void _scheduleFaceAnalyze() {
    if (!mounted || !_faceOn) return;
    if (_analyzing) {
      _facePending = true;
      return;
    }
    _runFaceAnalyze();
  }

  Future<void> _runFaceAnalyze() async {
    final jpeg = _latestFrame;
    if (jpeg == null) return;
    _analyzing = true;
    try {
      final fr = await FaceService.instance.analyzeFrame(jpeg);
      if (!mounted) return;
      setState(() {
        _faces = fr?.faces ?? const <FaceDetect>[];
        _faceFrameW = fr?.width ?? 0;
        _faceFrameH = fr?.height ?? 0;
      });
    } catch (e) {
      debugPrint('人脸分析异常: $e');
    } finally {
      _analyzing = false;
      if (mounted && _facePending && _faceOn) {
        _facePending = false;
        _scheduleFaceAnalyze();
      }
    }
  }

  void _toggleFace() {
    setState(() {
      _faceOn = !_faceOn;
      if (!_faceOn) {
        _faces = const <FaceDetect>[];
      }
    });
    if (_faceOn) {
      if (FaceService.instance.profileCount == 0) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('尚未注册人脸，请先到「机器人管理 → 人脸管理」添加'),
          duration: Duration(seconds: 3),
        ));
      }
      _scheduleFaceAnalyze();
    }
  }

  /// 将检测结果转为叠加层条目
  List<FaceOverlayItem> _overlayItems() {
    if (!_faceOn) return const <FaceOverlayItem>[];
    return <FaceOverlayItem>[
      for (final f in _faces)
        FaceOverlayItem(
          x: f.x,
          y: f.y,
          w: f.w,
          h: f.h,
          matched: f.name != null,
          label: f.name ??
              (FaceService.instance.profileCount == 0 ? '人脸' : '陌生人'),
        ),
    ];
  }

  // 注册模式：采集当前画面作为样本
  Future<void> _captureSample() async {
    final pid = widget.enrollProfileId;
    final jpeg = _latestFrame;
    if (pid == null || jpeg == null) return;
    setState(() => _capturing = true);
    final res = await FaceService.instance.addSample(pid, jpeg);
    if (!mounted) return;
    setState(() => _capturing = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res.message),
      duration: const Duration(seconds: 2),
      backgroundColor: res.ok ? Colors.green : Colors.redAccent,
    ));
  }

  @override
  void dispose() {
    // 恢复插件默认 DEBUG 日志级别，避免影响其他页面的 BLE 调试
    FlutterBluePlus.setLogLevel(LogLevel.debug).catchError((_) {});
    _videoSub?.cancel();
    // 引用计数释放；若无人使用，服务会取消订阅/关通知
    RobotCommandService.instance.detach(widget.device);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return Scaffold(
      appBar: AppBar(
        title: Text(_enrollMode ? '人脸注册样本采集' : '摄像头管理'),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        actions: _enrollMode
            ? null
            : <Widget>[
                // 人脸识别开关
                IconButton(
                  icon: Icon(
                    _faceOn ? Icons.face : Icons.face_outlined,
                    color: _faceOn ? const Color(0xFFFFD54F) : Colors.white,
                  ),
                  tooltip: _faceOn ? '关闭人脸识别' : '开启人脸识别',
                  onPressed: _toggleFace,
                ),
              ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 视频显示区（含人脸叠加层）
            Expanded(
              child: Container(
                color: Colors.black,
                width: double.infinity,
                alignment: Alignment.center,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    if (_latestFrame != null)
                      Image.memory(
                        _latestFrame!,
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                        // 偶发损坏帧解码失败时显示占位，等下一帧自动恢复
                        errorBuilder: (context, error, stack) => const Center(
                          child: Text(
                            '图像解码中...',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                      )
                    else
                      const Center(
                        child: Text(
                          '等待视频流...',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),
                    // 人脸框/姓名叠加（与 Image 同 letterbox 映射）
                    if (_faceOn && _faces.isNotEmpty)
                      FaceOverlay(
                        frameWidth: _faceFrameW,
                        frameHeight: _faceFrameH,
                        faces: _overlayItems(),
                      ),
                    // 人脸识别计数角标
                    if (_faceOn && _faces.isNotEmpty)
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '人脸 ${_faces.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    // 命令快捷条：推流开关 + 单帧拍照（需固件命令通道）
                    if (!_enrollMode && _cmdOk && !_starting)
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: _buildCmdStrip(),
                      ),
                  ],
                ),
              ),
            ),
            // 注册模式：样本采集面板
            if (_enrollMode) _buildEnrollPanel(primary),
            // 状态栏
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    _starting
                        ? Icons.sync
                        : (_videoOk ? Icons.videocam : Icons.videocam_off),
                    size: 18,
                    color: primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _status,
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '$_fps fps · $_frameCount帧',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 注册模式面板：显示档案与采集按钮
  Widget _buildEnrollPanel(Color primary) {
    final pid = widget.enrollProfileId;
    final svc = FaceService.instance;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: ValueListenableBuilder<int>(
        valueListenable: svc.revision,
        builder: (context, _, _) {
          final profile = pid == null ? null : svc.profileById(pid);
          final name = profile?.name ?? '（未找到档案）';
          final n = profile?.sampleCount ?? 0;
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '注册：$name',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      n == 0 ? '尚无样本，请正对镜头采集' : '已采集 $n 张样本（建议 3~5 张不同角度）',
                      style: TextStyle(
                        fontSize: 12,
                        color: n >= 3 ? Colors.green : Colors.orange.shade800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _capturing ? null : _captureSample,
                icon: _capturing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_a_photo, size: 18),
                label: Text(_capturing ? '采集中' : '采集当前人脸'),
                style: FilledButton.styleFrom(backgroundColor: primary),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  if (FaceService.instance.profileById(pid ?? '')?.sampleCount == 0) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('至少采集 1 张样本后再完成'),
                      duration: Duration(seconds: 2),
                    ));
                    return;
                  }
                  Navigator.of(context).pop();
                },
                style: FilledButton.styleFrom(backgroundColor: Colors.grey),
                child: const Text('完成'),
              ),
            ],
          );
        },
      ),
    );
  }
}
