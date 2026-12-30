import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:summer/screens/home/live2d_touch_regions.dart';

void main() {
  const viewSize = Size(1080, 2376);
  Offset local(double nx, double ny) => Offset(nx * 1080, ny * 2376);

  Live2DRegionHit? hit(double nx, double ny) =>
      Live2DTouchRegions.hitAt(Offset(nx, ny));

  Live2DRegionGesture? gesture({
    required Offset start,
    required Offset end,
    List<Offset>? path,
  }) {
    final tracker = Live2DRegionTouchTracker();
    tracker.begin(pointerId: 1, localPosition: start, viewSize: viewSize);
    for (final p in path ?? const <Offset>[]) {
      tracker.move(pointerId: 1, localPosition: p, viewSize: viewSize);
    }
    return tracker.end(pointerId: 1, localPosition: end, viewSize: viewSize);
  }

  test('head fine regions map to expected labels and coarse parent', () {
    expect(hit(0.4569, 0.2788)?.fineRegion?.label, '眼睛');
    expect(hit(0.546, 0.2788)?.fineRegion?.label, '眼睛');
    expect(hit(0.458, 0.2995)?.fineRegion?.label, '脸颊');
    expect(hit(0.54, 0.300)?.fineRegion?.label, '脸颊');
    expect(hit(0.501, 0.300)?.fineRegion?.label, '鼻子');
    expect(hit(0.500, 0.316)?.fineRegion?.label, '嘴');
    expect(hit(0.400, 0.285)?.fineRegion?.label, '耳朵');
    expect(hit(0.595, 0.285)?.fineRegion?.label, '耳朵');

    final hair = hit(0.500, 0.220);
    expect(hair?.coarseRegion.id, 'head');
    expect(hair?.fineRegion, isNull);

    // 原胸部/肚子已合并为上半身，并有新的细分区域。
    final belly = hit(0.500, 0.540);
    expect(belly?.coarseRegion.id, 'upper_body');
    expect(belly?.fineRegion?.label, '肚子');
  });

  test(
    'fine-region strokes stay specific, crosses inside head degrade to head',
    () {
      final eyeStart = local(0.425, 0.279);
      final eyeEnd = local(0.48, 0.279);
      final eyeGesture = gesture(start: eyeStart, end: eyeEnd);
      expect(eyeGesture, isNotNull);
      expect(eyeGesture!.region.id, 'head_eye_left');
      expect(eyeGesture.region.label, '眼睛');
      expect(eyeGesture.isStroke, isTrue);
      expect(eyeGesture.region.strokeMessage, '（用户摸了摸你的眼睛）');

      final eyeToCheek = gesture(
        start: local(0.425, 0.279),
        end: local(0.458, 0.2995),
      );
      expect(eyeToCheek, isNotNull);
      expect(eyeToCheek!.region.id, 'head');
      expect(eyeToCheek.region.strokeMessage, '（用户摸了摸你的头）');

      // 同一眼睛区域内轻触仍是细分区域点击。
      final eyeTap = gesture(
        start: local(0.44, 0.279),
        end: local(0.441, 0.279),
      );
      expect(eyeTap!.region.id, 'head_eye_left');
      expect(eyeTap.isStroke, isFalse);
      expect(eyeTap.region.tapMessage, '（用户碰了碰你的眼睛）');
    },
  );

  test('leaving the coarse head region invalidates; even after returning', () {
    final start = local(0.425, 0.279);
    final chest = local(0.5, 0.40);
    final back = local(0.46, 0.30);
    expect(gesture(start: start, end: chest), isNull);
    expect(
      gesture(start: start, end: start, path: [chest, back]),
      isNull,
      reason:
          'leaving head at any point must permanently invalidate the gesture',
    );
  });

  test(
    'paths between distinct head subregions remain valid and become head',
    () {
      final noseToMouth = gesture(
        start: local(0.50, 0.300),
        end: local(0.50, 0.316),
      );
      expect(noseToMouth, isNotNull);
      expect(noseToMouth!.region.id, 'head');
      expect(noseToMouth.isStroke, isTrue);

      final earToEar = gesture(
        start: local(0.400, 0.285),
        end: local(0.595, 0.285),
      );
      expect(earToEar, isNotNull);
      expect(earToEar!.region.id, 'head');
      expect(earToEar.region.strokeMessage, '（用户摸了摸你的头）');
    },
  );

  test(
    'marked ear parts outside the old head polygon still hit via fine priority',
    () {
      final point = const Offset(0.392, 0.300);
      expect(Live2DTouchRegions.head.contains(point), isFalse);
      final h = Live2DTouchRegions.hitAt(point);
      expect(h?.coarseRegion.id, 'head');
      expect(h?.fineRegion?.label, '耳朵');
    },
  );

  test('upper body fine regions and merged coarse parent', () {
    final neck = hit(0.500, 0.330);
    expect(neck?.coarseRegion.id, 'upper_body');
    expect(neck?.fineRegion?.label, '脖子');

    final chestCenter = hit(0.500, 0.400);
    expect(chestCenter?.coarseRegion.id, 'upper_body');
    expect(chestCenter?.fineRegion?.label, '胸口');

    final chest = hit(0.300, 0.420);
    expect(chest?.coarseRegion.id, 'upper_body');
    expect(chest?.fineRegion?.label, '胸部');

    final belly = hit(0.500, 0.540);
    expect(belly?.coarseRegion.id, 'upper_body');
    expect(belly?.fineRegion?.label, '肚子');

    // 旧粗区域常量不再存在：胸口是大区域内最优先的细分区域。
    final yellowStroke = gesture(
      start: local(0.43, 0.395),
      end: local(0.57, 0.395),
    );
    expect(yellowStroke?.region.id, 'upper_chest_center');
    expect(yellowStroke?.region.strokeMessage, '（用户摸了摸你的胸口）');
  });

  test(
    'crossing upper body subregions degrades to upper body; crossing big regions invalidates',
    () {
      final neckToChest = gesture(
        start: local(0.500, 0.330),
        end: local(0.500, 0.400),
      );
      expect(neckToChest, isNotNull);
      expect(neckToChest!.region.id, 'upper_body');
      expect(neckToChest.isStroke, isTrue);
      expect(neckToChest.region.strokeMessage, '（用户摸了摸你的上半身）');

      final chestToBelly = gesture(
        start: local(0.500, 0.400),
        end: local(0.500, 0.540),
      );
      expect(chestToBelly, isNotNull);
      expect(chestToBelly!.region.id, 'upper_body');

      final bellyToArm = gesture(
        start: local(0.500, 0.540),
        end: local(0.200, 0.600),
      );
      expect(bellyToArm, isNull);

      final neckToMouth = gesture(
        start: local(0.500, 0.330),
        end: local(0.500, 0.316),
      );
      expect(neckToMouth, isNull);
    },
  );
}
