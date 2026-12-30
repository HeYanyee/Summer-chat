import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

/// Live2D 可交互区域。
///
/// 多边形顶点为归一化坐标（0~1），相对于 Live2DView 的本地坐标：
/// `x / viewSize.width`、`y / viewSize.height`。
class Live2DRegion {
  final String id;

  /// 用于动作文案的部位名，例如：头部、胸部、右手臂。
  final String label;

  /// 可选的消息用简短名；头部大区域在跨细分区域时使用「头」。
  final String? gestureLabel;

  /// 上级大区域的 id；null 表示这是一个大区域。
  final String? parentId;

  /// 归一化坐标多边形（按顺序首尾相连）。
  final List<Offset> polygon;

  const Live2DRegion({
    required this.id,
    required this.label,
    required this.polygon,
    this.gestureLabel,
    this.parentId,
  });

  bool get isSubRegion => parentId != null;

  /// 射线法判断点是否在多边形内。
  bool contains(Offset normalizedPoint) {
    if (polygon.length < 3) return false;
    var inside = false;
    var j = polygon.length - 1;
    for (var i = 0; i < polygon.length; i++) {
      final a = polygon[i];
      final b = polygon[j];
      final crosses =
          (a.dy > normalizedPoint.dy) != (b.dy > normalizedPoint.dy);
      if (crosses) {
        final x =
            (b.dx - a.dx) * (normalizedPoint.dy - a.dy) / (b.dy - a.dy) + a.dx;
        if (normalizedPoint.dx < x) {
          inside = !inside;
        }
      }
      j = i;
    }
    return inside;
  }

  String get _messageLabel => gestureLabel ?? label;

  String get tapMessage => '（用户碰了碰你的$_messageLabel）';

  String get strokeMessage => '（用户摸了摸你的$_messageLabel）';
}

/// 一次命中的层级结果：大区域 + 可选的细分区域。
class Live2DRegionHit {
  final Live2DRegion coarseRegion;
  final Live2DRegion? fineRegion;

  const Live2DRegionHit({required this.coarseRegion, this.fineRegion});
}

/// 根据用户手绘标定图提取的 Rafael 触摸分区。
///
/// 注意：这里的“左/右”按模型自身视角命名：
/// - right_arm = 模型右手臂（屏幕左侧，蓝色标定）
/// - left_arm  = 模型左手臂（屏幕右侧，绿色标定）
class Live2DTouchRegions {
  static const Live2DRegion head = Live2DRegion(
    id: 'head',
    label: '头部',
    gestureLabel: '头',
    polygon: [
      Offset(0.5204, 0.1928),
      Offset(0.4648, 0.1944),
      Offset(0.4333, 0.2008),
      Offset(0.3880, 0.2231),
      Offset(0.3741, 0.2424),
      Offset(0.3741, 0.2673),
      Offset(0.3954, 0.2820),
      Offset(0.3991, 0.2912),
      Offset(0.4296, 0.3102),
      Offset(0.4926, 0.3329),
      Offset(0.5130, 0.3329),
      Offset(0.5444, 0.3232),
      Offset(0.6111, 0.2879),
      Offset(0.6250, 0.2753),
      Offset(0.6287, 0.2407),
      Offset(0.6213, 0.2264),
      Offset(0.5796, 0.2024),
    ],
  );

  /// 原「胸部」和「肚子」合并后的粗粒度上半身区域（轮廓为两区域并集）。
  static const Live2DRegion upperBody = Live2DRegion(
    id: 'upper_body',
    label: '上半身',
    polygon: [
      Offset(0.7472, 0.3763),
      Offset(0.6611, 0.3620),
      Offset(0.6528, 0.3540),
      Offset(0.6389, 0.3552),
      Offset(0.6343, 0.3476),
      Offset(0.6157, 0.3506),
      Offset(0.5491, 0.3380),
      Offset(0.5343, 0.3443),
      Offset(0.4472, 0.3396),
      Offset(0.3981, 0.3556),
      Offset(0.3074, 0.3683),
      Offset(0.2694, 0.3792),
      Offset(0.2897, 0.4676),
      Offset(0.3046, 0.4844),
      Offset(0.3250, 0.5463),
      Offset(0.3361, 0.5577),
      Offset(0.3250, 0.5644),
      Offset(0.3250, 0.5795),
      Offset(0.3426, 0.5943),
      Offset(0.3704, 0.5972),
      Offset(0.5861, 0.5972),
      Offset(0.6565, 0.5875),
      Offset(0.6741, 0.5623),
      Offset(0.6778, 0.5181),
      Offset(0.6980, 0.4676),
      Offset(0.7093, 0.4617),
      Offset(0.7231, 0.4301),
      Offset(0.7296, 0.3843),
      Offset(0.7472, 0.3805),
    ],
  );

  static const Live2DRegion rightArm = Live2DRegion(
    id: 'right_arm',
    label: '右手臂',
    polygon: [
      Offset(0.2417, 0.3843),
      Offset(0.2269, 0.4003),
      Offset(0.1852, 0.5114),
      Offset(0.1639, 0.5370),
      Offset(0.1639, 0.5606),
      Offset(0.1537, 0.5690),
      Offset(0.1398, 0.6166),
      Offset(0.1639, 0.6355),
      Offset(0.1852, 0.6439),
      Offset(0.1926, 0.6553),
      Offset(0.1926, 0.6801),
      Offset(0.2204, 0.7407),
      Offset(0.2380, 0.7487),
      Offset(0.2889, 0.7487),
      Offset(0.3000, 0.7441),
      Offset(0.2963, 0.7029),
      Offset(0.2889, 0.6995),
      Offset(0.2889, 0.6839),
      Offset(0.2787, 0.6801),
      Offset(0.2824, 0.6486),
      Offset(0.3176, 0.6229),
      Offset(0.3204, 0.5644),
      Offset(0.3037, 0.4878),
      Offset(0.2889, 0.4680),
      Offset(0.2722, 0.3872),
      Offset(0.2685, 0.3792),
    ],
  );

  static const Live2DRegion leftArm = Live2DRegion(
    id: 'left_arm',
    label: '左手臂',
    polygon: [
      Offset(0.7509, 0.3809),
      Offset(0.7306, 0.3843),
      Offset(0.7241, 0.4301),
      Offset(0.7102, 0.4617),
      Offset(0.6991, 0.4684),
      Offset(0.6750, 0.5370),
      Offset(0.6815, 0.5892),
      Offset(0.6713, 0.6195),
      Offset(0.6750, 0.6275),
      Offset(0.7130, 0.6423),
      Offset(0.7241, 0.6553),
      Offset(0.7167, 0.6898),
      Offset(0.7028, 0.7075),
      Offset(0.7028, 0.7281),
      Offset(0.6926, 0.7365),
      Offset(0.6926, 0.7428),
      Offset(0.7028, 0.7471),
      Offset(0.7611, 0.7424),
      Offset(0.7787, 0.7361),
      Offset(0.8139, 0.6658),
      Offset(0.8139, 0.6456),
      Offset(0.8380, 0.6389),
      Offset(0.8519, 0.6258),
      Offset(0.8352, 0.5467),
      Offset(0.8139, 0.4941),
      Offset(0.8037, 0.4857),
      Offset(0.8037, 0.4684),
      Offset(0.7926, 0.4651),
      Offset(0.7787, 0.3986),
    ],
  );

  // ===================== 头部细分区域 =====================
  // 由用户绘制的 head_annotated.png 提取，映射回 1080×2376 标定画布后
  // 归一化为 0~1。红=眼睛，黑=脸颊，黄=鼻子，绿=嘴，蓝=耳朵；
  // 除耳朵外均用矩形近似，其余头部区域仍由 head 大区域覆盖。

  static const Live2DRegion headEyeLeft = Live2DRegion(
    id: 'head_eye_left',
    label: '眼睛',
    parentId: 'head',
    polygon: [
      Offset(0.4185, 0.2677),
      Offset(0.4954, 0.2677),
      Offset(0.4954, 0.2900),
      Offset(0.4185, 0.2900),
    ],
  );

  static const Live2DRegion headEyeRight = Live2DRegion(
    id: 'head_eye_right',
    label: '眼睛',
    parentId: 'head',
    polygon: [
      Offset(0.5083, 0.2677),
      Offset(0.5833, 0.2677),
      Offset(0.5833, 0.2900),
      Offset(0.5083, 0.2900),
    ],
  );

  static const Live2DRegion headNose = Live2DRegion(
    id: 'head_nose',
    label: '鼻子',
    parentId: 'head',
    polygon: [
      Offset(0.4880, 0.2917),
      Offset(0.5139, 0.2917),
      Offset(0.5139, 0.3093),
      Offset(0.4880, 0.3093),
    ],
  );

  static const Live2DRegion headMouth = Live2DRegion(
    id: 'head_mouth',
    label: '嘴',
    parentId: 'head',
    polygon: [
      Offset(0.4694, 0.3089),
      Offset(0.5306, 0.3089),
      Offset(0.5306, 0.3237),
      Offset(0.4694, 0.3237),
    ],
  );

  static const Live2DRegion headCheekLeft = Live2DRegion(
    id: 'head_cheek_left',
    label: '脸颊',
    parentId: 'head',
    polygon: [
      Offset(0.4287, 0.2900),
      Offset(0.4880, 0.2900),
      Offset(0.4880, 0.3098),
      Offset(0.4287, 0.3098),
    ],
  );

  static const Live2DRegion headCheekRight = Live2DRegion(
    id: 'head_cheek_right',
    label: '脸颊',
    parentId: 'head',
    polygon: [
      Offset(0.5139, 0.2891),
      Offset(0.5685, 0.2891),
      Offset(0.5685, 0.3098),
      Offset(0.5139, 0.3098),
    ],
  );

  static const Live2DRegion headEarLeft = Live2DRegion(
    id: 'head_ear_left',
    label: '耳朵',
    parentId: 'head',
    polygon: [
      Offset(0.3898, 0.2702),
      Offset(0.3898, 0.3030),
      Offset(0.4278, 0.3030),
      Offset(0.4278, 0.2912),
      Offset(0.4306, 0.2896),
      Offset(0.4176, 0.2883),
      Offset(0.4176, 0.2702),
    ],
  );

  static const Live2DRegion headEarRight = Live2DRegion(
    id: 'head_ear_right',
    label: '耳朵',
    parentId: 'head',
    polygon: [
      Offset(0.5833, 0.2723),
      Offset(0.5833, 0.2891),
      Offset(0.5694, 0.2900),
      Offset(0.5694, 0.3022),
      Offset(0.6065, 0.3026),
      Offset(0.6065, 0.2723),
    ],
  );

  // ===================== 上半身细分区域 =====================
  // 由用户绘制的 grid_annotated.png 提取并归一化（1080×2376）：
  // 红=脖子，黄=胸口，蓝=胸部，绿=肚子。

  static const Live2DRegion upperNeck = Live2DRegion(
    id: 'upper_neck',
    label: '脖子',
    parentId: 'upper_body',
    polygon: [
      Offset(0.4352, 0.3157),
      Offset(0.4352, 0.3481),
      Offset(0.5676, 0.3472),
      Offset(0.5676, 0.3157),
    ],
  );

  static const Live2DRegion upperChestCenter = Live2DRegion(
    id: 'upper_chest_center',
    label: '胸口',
    parentId: 'upper_body',
    polygon: [
      Offset(0.3991, 0.3485),
      Offset(0.3991, 0.4571),
      Offset(0.6000, 0.4571),
      Offset(0.6000, 0.3485),
    ],
  );

  static const Live2DRegion upperChest = Live2DRegion(
    id: 'upper_chest',
    label: '胸部',
    parentId: 'upper_body',
    polygon: [
      Offset(0.2537, 0.3788),
      Offset(0.3019, 0.4819),
      Offset(0.3241, 0.4785),
      Offset(0.6870, 0.4878),
      Offset(0.7333, 0.3801),
      Offset(0.6037, 0.3548),
      Offset(0.6009, 0.4571),
      Offset(0.3991, 0.4575),
      Offset(0.3981, 0.3506),
    ],
  );

  static const Live2DRegion upperBelly = Live2DRegion(
    id: 'upper_belly',
    label: '肚子',
    parentId: 'upper_body',
    polygon: [
      Offset(0.3019, 0.4836),
      Offset(0.3278, 0.5720),
      Offset(0.3472, 0.5913),
      Offset(0.4611, 0.5972),
      Offset(0.5963, 0.5972),
      Offset(0.6481, 0.5913),
      Offset(0.6870, 0.5025),
      Offset(0.6843, 0.4882),
      Offset(0.5676, 0.4836),
      Offset(0.4093, 0.4853),
      Offset(0.3204, 0.4790),
    ],
  );

  /// 命中优先级：小五官优先，其次脸颊、耳朵。
  static const List<Live2DRegion> headSubRegions = [
    headEyeLeft,
    headEyeRight,
    headNose,
    headMouth,
    headCheekLeft,
    headCheekRight,
    headEarLeft,
    headEarRight,
  ];

  /// 上半身细分命中顺序：胸口 > 胸部 > 肚子 > 脖子。
  /// 胸口黄色矩形覆盖在蓝色胸部中央，因此先判断胸口。
  static const List<Live2DRegion> upperSubRegions = [
    upperChestCenter,
    upperChest,
    upperBelly,
    upperNeck,
  ];

  /// 命中优先级：头部 → 上半身 → 右手臂 → 左手臂。
  static const List<Live2DRegion> all = [head, upperBody, rightArm, leftArm];

  /// 只判断大区域。
  static Live2DRegion? regionAt(Offset normalizedPoint) {
    for (final region in all) {
      if (region.contains(normalizedPoint)) return region;
    }
    return null;
  }

  /// 判断头部大区域内的细分区域。
  static Live2DRegion? headSubRegionAt(Offset normalizedPoint) {
    for (final region in headSubRegions) {
      if (region.contains(normalizedPoint)) return region;
    }
    return null;
  }

  /// 判断上半身大区域内的细分区域。
  static Live2DRegion? upperSubRegionAt(Offset normalizedPoint) {
    for (final region in upperSubRegions) {
      if (region.contains(normalizedPoint)) return region;
    }
    return null;
  }

  /// 同时返回大区域和细分区域。头部细分优先于上半身细分：
  /// 脖子标注顶部与旧嘴部区域略有重叠，仍优先保留此前确认的嘴部行为。
  /// 未标注区域仍只按原 head / 上半身合并多边形判断。
  static Live2DRegionHit? hitAt(Offset normalizedPoint) {
    final headFine = headSubRegionAt(normalizedPoint);
    if (headFine != null) {
      return Live2DRegionHit(coarseRegion: head, fineRegion: headFine);
    }
    final upperFine = upperSubRegionAt(normalizedPoint);
    if (upperFine != null) {
      return Live2DRegionHit(coarseRegion: upperBody, fineRegion: upperFine);
    }
    final coarse = regionAt(normalizedPoint);
    if (coarse == null) return null;
    return Live2DRegionHit(coarseRegion: coarse);
  }
}

/// 一次已完成的区域手势判定结果。
class Live2DRegionGesture {
  /// 有效命中的区域：稳定停留在同一细分区域时为细分区域，
  /// 否则为所属大区域（用于跨细分区域时退化为「摸了摸头 / 上半身」）。
  final Live2DRegion region;

  /// true = 同一（细分）区域内滑动（摸了摸）；false = 点击（碰了碰）。
  final bool isStroke;

  const Live2DRegionGesture({required this.region, required this.isStroke});

  String get message => isStroke ? region.strokeMessage : region.tapMessage;
}

/// 单指触摸状态机（纯逻辑，便于单元测试）。
///
/// 规则：
/// - 整个移动过程都必须停留在起点所属的大区域内，否则永久失效；
/// - 若起点在某个细分区域且整个过程中始终没有离开该细分区域，
///   返回细分区域文案；一旦进入其他细分区域或未细分区域，仍属于同一
///   大区域，但返回大区域文案（例如「头」「上半身」）；
/// - 起点与终点都在同一个区域且整个移动过程未离开，且位移超过
///   [tapMaxDistance] 视为滑动，否则视为点击。
class Live2DRegionTouchTracker {
  /// 点击/滑动的位移分界（逻辑像素）。
  static const double tapMaxDistance = 12.0;

  /// 相邻事件之间每约 2 逻辑像素采样一次，避免快速滑动跳过小区域。
  static const double _pathSampleStepPixels = 2.0;

  int? _pointerId;
  Offset? _startPosition;
  Offset? _lastPosition;
  Live2DRegion? _startCoarseRegion;
  Live2DRegion? _stableFineRegion;
  bool _fineStable = false;
  double _maxDistance = 0;
  bool _invalid = false;

  bool get isTracking => _pointerId != null && _startCoarseRegion != null;

  static Offset? _normalize(Offset localPosition, Size viewSize) {
    if (viewSize.width <= 0 || viewSize.height <= 0) return null;
    return Offset(
      localPosition.dx / viewSize.width,
      localPosition.dy / viewSize.height,
    );
  }

  void begin({
    required int pointerId,
    required Offset localPosition,
    required Size viewSize,
  }) {
    _pointerId = pointerId;
    _startPosition = localPosition;
    _lastPosition = localPosition;
    _maxDistance = 0;
    _invalid = false;
    final normalized = _normalize(localPosition, viewSize);
    final hit = normalized == null
        ? null
        : Live2DTouchRegions.hitAt(normalized);
    _startCoarseRegion = hit?.coarseRegion;
    _stableFineRegion = hit?.fineRegion;
    _fineStable = hit?.fineRegion != null;
  }

  void move({
    required int pointerId,
    required Offset localPosition,
    required Size viewSize,
  }) {
    if (_pointerId != pointerId) return;
    final startRegion = _startCoarseRegion;
    final startPosition = _startPosition;
    if (startRegion == null || startPosition == null || _invalid) return;

    final delta = (localPosition - startPosition).distance;
    if (delta > _maxDistance) _maxDistance = delta;

    _advancePathTo(localPosition, viewSize);
  }

  /// 某个事件可能跨越整个小区域，沿上一触点→当前触点之间补采样。
  void _advancePathTo(Offset localPosition, Size viewSize) {
    final last = _lastPosition;
    if (last == null) {
      _evaluateSample(_normalize(localPosition, viewSize));
      _lastPosition = localPosition;
      return;
    }
    final distance = (localPosition - last).distance;
    final steps = math.max(1, (distance / _pathSampleStepPixels).ceil());
    for (var i = 1; i <= steps; i++) {
      final sample = Offset.lerp(last, localPosition, i / steps)!;
      _evaluateSample(_normalize(sample, viewSize));
      if (_invalid) break;
    }
    _lastPosition = localPosition;
  }

  void _evaluateSample(Offset? normalized) {
    if (_invalid) return;
    final startRegion = _startCoarseRegion;
    if (startRegion == null || normalized == null) {
      _invalid = true;
      return;
    }
    final hit = Live2DTouchRegions.hitAt(normalized);
    if (hit == null || hit.coarseRegion.id != startRegion.id) {
      _invalid = true;
      return;
    }
    if (_fineStable &&
        (hit.fineRegion == null ||
            hit.fineRegion!.id != _stableFineRegion?.id)) {
      _fineStable = false;
    }
  }

  /// 多指触摸开始等情况：当前候选永久失效。
  void invalidate() {
    if (_pointerId != null) _invalid = true;
  }

  /// 指针抬起时调用；只有有效手势才返回结果。
  Live2DRegionGesture? end({
    required int pointerId,
    required Offset localPosition,
    required Size viewSize,
  }) {
    if (_pointerId != pointerId) return null;

    final startRegion = _startCoarseRegion;
    final startPosition = _startPosition;
    if (startRegion != null && startPosition != null && !_invalid) {
      final delta = (localPosition - startPosition).distance;
      if (delta > _maxDistance) _maxDistance = delta;
      _advancePathTo(localPosition, viewSize);
    }

    final invalid = _invalid;
    final fineStable = _fineStable;
    final stableFine = _stableFineRegion;
    final maxDistance = _maxDistance;
    _clear();

    if (startRegion == null || startPosition == null || invalid) return null;

    final region = fineStable && stableFine != null ? stableFine : startRegion;
    return Live2DRegionGesture(
      region: region,
      isStroke: maxDistance > tapMaxDistance,
    );
  }

  void cancel() => _clear();

  void _clear() {
    _pointerId = null;
    _startPosition = null;
    _lastPosition = null;
    _startCoarseRegion = null;
    _stableFineRegion = null;
    _fineStable = false;
    _maxDistance = 0;
    _invalid = false;
  }
}
