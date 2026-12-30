import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart'
    as mlkit;
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../models/face_profile.dart';

/// 一帧画面里检测到的一张脸（像素坐标，相对分析用图像尺寸）。
class FaceDetect {
  final double x, y, w, h;
  final double yawDeg; // 左右转头角，未给出时 double.nan
  final double eyeDistPx; // 双眼像素距离，小于阈值视为太小不可识别
  final int measured; // 检测到的关键点数量
  final int trackingId; // 连续帧跟踪 id，-1 表示未启用
  final String? name; // 命中已注册人脸时为其姓名，否则 null
  final double bestScore; // 与注册样本的最佳距离（越小越像），无注册人脸时为 1

  const FaceDetect({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.yawDeg,
    required this.eyeDistPx,
    required this.measured,
    required this.trackingId,
    required this.name,
    required this.bestScore,
  });
}

/// 一帧的检测结果；[width]/[height] 为实际送入检测器的像素尺寸。
class FaceFrame {
  final int width, height;
  final List<FaceDetect> faces;

  const FaceFrame({required this.width, required this.height, required this.faces});

  bool get hasFace => faces.isNotEmpty;
}

/// 注册/采集样本的结果
class EnrollResult {
  final bool ok;
  final String message;
  final int sampleIndex; // 本次采集为第几个样本（1 起），失败为 -1

  const EnrollResult.ok(this.sampleIndex, this.message)
      : ok = true;
  const EnrollResult.fail(this.message)
      : ok = false,
        sampleIndex = -1;
}

/// 手机本地人脸识别服务（单例）。
///
/// - 检测：google_mlkit_face_detection（模型随 SDK 打包，完全离线）。
/// - 喂图：JPEG → image 解码/缩放 → RGBA 字节 → InputImage.fromBitmap。
/// - 识别：10 个脸部关键点两两距离 / 眼距 的几何描述子，与已注册样本
///   在共有维度上取平均绝对差，越小越像（平移缩放无关）。
class FaceService {
  FaceService._();

  static final FaceService instance = FaceService._();

  /// 匹配阈值：描述子平均绝对差低于该值判定为同一个人。
  /// 可在日志中观察 bestScore 后微调。
  static const double matchThreshold = 0.20;

  /// 分析时图片最长边（像素）。机器人帧一般不大，无需放大。
  static const int _analyzeMaxDim = 640;

  /// 注册时图片最长边（大一点关键点更稳，同时用于裁剪头像）。
  static const int _enrollMaxDim = 900;

  /// 参与描述子计算的关键点顺序（10 个）。
  static const List<mlkit.FaceLandmarkType> _lmOrder = [
    mlkit.FaceLandmarkType.leftEye,
    mlkit.FaceLandmarkType.rightEye,
    mlkit.FaceLandmarkType.noseBase,
    mlkit.FaceLandmarkType.leftMouth,
    mlkit.FaceLandmarkType.rightMouth,
    mlkit.FaceLandmarkType.bottomMouth,
    mlkit.FaceLandmarkType.leftEar,
    mlkit.FaceLandmarkType.rightEar,
    mlkit.FaceLandmarkType.leftCheek,
    mlkit.FaceLandmarkType.rightCheek,
  ];

  /// 描述子长度：10 个点两两组合 C(10,2)=45
  static const int _descLen = 45;

  List<FaceProfile> _profiles = <FaceProfile>[];
  mlkit.FaceDetector? _detector;
  bool _android = false;
  bool _ready = false;
  Future<void>? _initFuture;

  /// 数据变更通知（列表 UI 监听刷新）
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  List<FaceProfile> get profiles => List<FaceProfile>.unmodifiable(_profiles);

  int get profileCount => _profiles.length;

  FaceProfile? profileById(String id) {
    for (final p in _profiles) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// 当前设备是否支持（仅 Android 有原生实现；Windows 调试时静默返回空结果）。
  bool get supported => _android;

  /// 确保持久化已加载、检测器已创建（幂等）。
  Future<void> ensureReady() {
    _android = !kIsWeb && Platform.isAndroid;
    return _initFuture ??= _doInit();
  }

  Future<void> _doInit() async {
    try {
      await _load();
    } catch (e) {
      debugPrint('人脸数据加载失败: $e');
    }
    _ready = true;
    revision.value++;
  }

  bool get isReady => _ready;

  // ---------------------------------------------------------------------------
  // 持久化
  // ---------------------------------------------------------------------------

  Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}faces.json');
  }

  Future<void> _load() async {
    final f = await _file();
    if (!await f.exists()) return;
    final text = await f.readAsString();
    if (text.trim().isEmpty) return;
    final data = jsonDecode(text) as List<dynamic>;
    _profiles = data
        .map<FaceProfile>((dynamic e) => FaceProfile.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _save() async {
    final f = await _file();
    await f.writeAsString(jsonEncode(_profiles.map((p) => p.toJson()).toList()));
  }

  void _notify() {
    revision.value++;
  }

  // ---------------------------------------------------------------------------
  // 档案管理
  // ---------------------------------------------------------------------------

  /// 新建空档案（随后用 addSample 采集样本）。
  Future<FaceProfile> createProfile(String name) async {
    await ensureReady();
    final p = FaceProfile(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    _profiles.add(p);
    await _save();
    _notify();
    return p;
  }

  /// 删除档案。
  Future<void> deleteProfile(String id) async {
    await ensureReady();
    _profiles.removeWhere((p) => p.id == id);
    await _save();
    _notify();
  }

  // ---------------------------------------------------------------------------
  // 检测 / 识别
  // ---------------------------------------------------------------------------

  /// 对一帧 JPEG 做检测 + 身份识别，返回像素坐标结果。
  /// 无法解码/不支持时返回 null。
  Future<FaceFrame?> analyzeFrame(Uint8List jpeg) async {
    await ensureReady();
    if (!_android) return null;
    final det = await _getDetector();
    final decoded = _decodeScaled(jpeg, _analyzeMaxDim);
    if (decoded == null) return null;
    final image = decoded.$1;
    final w = image.width, h = image.height;
    final faces = await _detect(det, image, w, h);
    final results = <FaceDetect>[];
    for (final f in faces) {
      final rec = _recognize(f);
      results.add(FaceDetect(
        x: f.boundingBox.left.toDouble(),
        y: f.boundingBox.top.toDouble(),
        w: f.boundingBox.width.toDouble(),
        h: f.boundingBox.height.toDouble(),
        yawDeg: f.headEulerAngleY ?? double.nan,
        eyeDistPx: _eyeDist(f),
        measured: _measuredCount(f),
        trackingId: f.trackingId ?? -1,
        name: rec.name,
        bestScore: rec.score,
      ));
    }
    return FaceFrame(width: w, height: h, faces: results);
  }

  /// 给档案追加一个样本：从 [jpeg] 中选最大且质量合格的脸提取描述子。
  /// 首个样本同时生成头像缩略图。任何异常都以失败结果返回（UI 直接提示）。
  Future<EnrollResult> addSample(String profileId, Uint8List jpeg) async {
    await ensureReady();
    if (!_android) {
      return const EnrollResult.fail('当前设备不支持人脸识别（需 Android）');
    }
    final profile = profileById(profileId);
    if (profile == null) return const EnrollResult.fail('档案不存在');
    try {
      final det = await _getDetector();
      final decoded = _decodeScaled(jpeg, _enrollMaxDim);
      if (decoded == null) return const EnrollResult.fail('图片解码失败');
      final image = decoded.$1;
      final w = image.width, h = image.height;
      final faces = await _detect(det, image, w, h);
      if (faces.isEmpty) return const EnrollResult.fail('未检测到人脸，请正对镜头');
      if (faces.length > 1) {
        // 多张脸时取最大的（眼距最大者）
        faces.sort((a, b) => _eyeDist(b).compareTo(_eyeDist(a)));
      }
      final face = faces.first;

      // 质量门槛
      final eye = _eyeDist(face);
      if (eye < w * 0.04) {
        return const EnrollResult.fail('人脸太小，请靠近一些再采集');
      }
      final yaw = face.headEulerAngleY;
      if (yaw != null && yaw.abs() > 35) {
        return const EnrollResult.fail('请正对镜头（侧面角度过大）');
      }
      final desc = _descriptor(face);
      if (desc == null) {
        return const EnrollResult.fail('关键点不足，请保证光线充足并正对镜头');
      }
      profile.samples.add(desc);
      if (profile.avatarBase64 == null) {
        try {
          profile.avatarBase64 = _makeAvatar(image, face.boundingBox);
        } catch (e) {
          debugPrint('生成头像失败: $e');
        }
      }
      await _save();
      _notify();
      return EnrollResult.ok(
          profile.sampleCount, '已采集第 ${profile.sampleCount} 个样本');
    } catch (e) {
      debugPrint('采集样本异常: $e');
      return EnrollResult.fail('采集失败，请重试');
    }
  }

  // ---------------------------------------------------------------------------
  // 检测核心
  // ---------------------------------------------------------------------------

  Future<mlkit.FaceDetector> _getDetector() async {
    _detector ??= mlkit.FaceDetector(
      options: mlkit.FaceDetectorOptions(
        enableLandmarks: true, // 关键点（识别用）
        enableContours: false,
        enableClassification: false,
        enableTracking: true,
        minFaceSize: 0.08,
        performanceMode: mlkit.FaceDetectorMode.accurate,
      ),
    );
    return _detector!;
  }

  /// 解码并（如需）等比缩放到 [maxDim]，返回 (image, 实际宽, 实际高)。
  /// [jpeg] 可能带任意 JPEG 尺寸；损坏图片返回 null（不抛异常）。
  (img.Image, int, int)? _decodeScaled(Uint8List jpeg, int maxDim) {
    try {
      final decoded = img.decodeImage(jpeg);
      if (decoded == null) return null;
      var image = decoded;
      final longer = math.max(image.width, image.height);
      if (longer > maxDim) {
        final scale = maxDim / longer;
        image = img.copyResize(
          image,
          width: math.max(1, (image.width * scale).round()),
          height: math.max(1, (image.height * scale).round()),
          interpolation: img.Interpolation.linear,
        );
      }
      return (image, image.width, image.height);
    } catch (e) {
      debugPrint('图片解码失败: $e');
      return null;
    }
  }

  Future<List<mlkit.Face>> _detect(
      mlkit.FaceDetector det, img.Image image, int w, int h) async {
    // image.getBytes 会自动补/转成 RGBA 4 通道
    final rgba = image.getBytes(order: img.ChannelOrder.rgba, alpha: 255);
    final input = mlkit.InputImage.fromBitmap(
      bitmap: rgba,
      width: w,
      height: h,
      rotation: 0,
    );
    try {
      return await det.processImage(input);
    } catch (e) {
      debugPrint('人脸检测异常: $e');
      return const <mlkit.Face>[];
    }
  }

  // ---------------------------------------------------------------------------
  // 几何描述子（10 点两两距离 / 眼距）
  // ---------------------------------------------------------------------------

  double _eyeDist(mlkit.Face f) {
    final le = f.landmarks[mlkit.FaceLandmarkType.leftEye]?.position;
    final re = f.landmarks[mlkit.FaceLandmarkType.rightEye]?.position;
    if (le == null || re == null) return 0;
    final dx = (le.x - re.x).toDouble();
    final dy = (le.y - re.y).toDouble();
    return math.sqrt(dx * dx + dy * dy);
  }

  int _measuredCount(mlkit.Face f) {
    var n = 0;
    for (final t in _lmOrder) {
      if (f.landmarks[t] != null) n++;
    }
    return n;
  }

  /// 计算描述子；眼距缺失或有效点 < 4 时返回 null。
  List<double?>? _descriptor(mlkit.Face f) {
    final eye = _eyeDist(f);
    if (eye < 1e-3) return null;
    final pts = List<({double x, double y})?>.filled(_lmOrder.length, null);
    var measured = 0;
    for (var i = 0; i < _lmOrder.length; i++) {
      final p = f.landmarks[_lmOrder[i]]?.position;
      if (p != null) {
        pts[i] = (x: p.x.toDouble(), y: p.y.toDouble());
        measured++;
      }
    }
    if (measured < 4) return null;
    final desc = List<double?>.filled(_descLen, null);
    var idx = 0;
    for (var i = 0; i < _lmOrder.length; i++) {
      final a = pts[i];
      if (a == null) {
        idx += _lmOrder.length - 1 - i;
        continue;
      }
      for (var j = i + 1; j < _lmOrder.length; j++) {
        final b = pts[j];
        if (b == null) {
          desc[idx] = null;
        } else {
          final dx = a.x - b.x, dy = a.y - b.y;
          final d = math.sqrt(dx * dx + dy * dy) / eye;
          desc[idx] = (d * 10000).round() / 10000.0;
        }
        idx++;
      }
    }
    return desc;
  }

  // ---------------------------------------------------------------------------
  // 身份匹配
  // ---------------------------------------------------------------------------

  ({String? name, double score}) _recognize(mlkit.Face f) {
    if (_profiles.isEmpty) return (name: null, score: 1);
    final desc = _descriptor(f);
    if (desc == null) return (name: null, score: 1);
    String? bestName;
    var best = 1e9;
    for (final p in _profiles) {
      for (final s in p.samples) {
        final (score, common) = _compare(desc, s);
        if (common >= 6 && score < best) {
          best = score;
          bestName = p.name;
        }
      }
    }
    if (bestName == null) return (name: null, score: 1);
    if (best > matchThreshold) {
      return (name: null, score: best);
    }
    return (name: bestName, score: best);
  }

  /// 在两个描述子共有维度上求平均绝对差。
  (double, int) _compare(List<double?> a, List<double?> b) {
    var sum = 0.0;
    var common = 0;
    final n = math.min(a.length, b.length);
    for (var i = 0; i < n; i++) {
      final av = a[i], bv = b[i];
      if (av == null || bv == null) continue;
      sum += (av - bv).abs();
      common++;
    }
    if (common == 0) return (1e9, 0);
    return (sum / common, common);
  }

  // ---------------------------------------------------------------------------
  // 头像
  // ---------------------------------------------------------------------------

  String? _makeAvatar(img.Image src, Rect box) {
    var x = box.left.toInt();
    var y = box.top.toInt();
    var w = box.width.toInt();
    var h = box.height.toInt();
    // 略向外扩，避免裁掉下巴/额头
    final cx = x + w / 2, cy = y + h / 2;
    final halfW = (w * 0.9).toInt().clamp(1, src.width ~/ 2);
    final halfH = (h * 1.15).toInt().clamp(1, src.height ~/ 2);
    x = (cx - halfW).round().clamp(0, src.width - 1);
    y = (cy - halfH).round().clamp(0, src.height - 1);
    w = math.min(2 * halfW, src.width - x);
    h = math.min(2 * halfH, src.height - y);
    var crop = img.copyCrop(src, x: x, y: y, width: w, height: h);
    if (math.max(crop.width, crop.height) > 220) {
      final scale = 220.0 / math.max(crop.width, crop.height);
      crop = img.copyResize(
        crop,
        width: math.max(1, (crop.width * scale).round()),
        height: math.max(1, (crop.height * scale).round()),
        interpolation: img.Interpolation.average,
      );
    }
    final bytes = img.encodeJpg(crop, quality: 82);
    return base64Encode(bytes);
  }
}
