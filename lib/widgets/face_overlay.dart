import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 一帧画面上的单个脸叠加元素（像素坐标，相对送入检测的帧宽高）。
class FaceOverlayItem {
  final double x, y, w, h;
  final String label;
  final bool matched;

  const FaceOverlayItem({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.label,
    required this.matched,
  });
}

/// 摄像头画面的人脸叠加层。
///
/// 输入一帧的检测结果（像素坐标 + 帧宽高），按与底层 Image BoxFit.contain
/// 相同的 letterbox 映射绘制人脸框与姓名标签，保证框与画面位置对齐。
class FaceOverlay extends StatelessWidget {
  final int frameWidth;
  final int frameHeight;
  final List<FaceOverlayItem> faces;

  const FaceOverlay({
    super.key,
    required this.frameWidth,
    required this.frameHeight,
    required this.faces,
  });

  @override
  Widget build(BuildContext context) {
    if (frameWidth <= 0 || frameHeight <= 0 || faces.isEmpty) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _FaceOverlayPainter(
          frameWidth: frameWidth,
          frameHeight: frameHeight,
          faces: faces,
        ),
      ),
    );
  }
}

class _FaceOverlayPainter extends CustomPainter {
  final int frameWidth;
  final int frameHeight;
  final List<FaceOverlayItem> faces;

  _FaceOverlayPainter({
    required this.frameWidth,
    required this.frameHeight,
    required this.faces,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (frameWidth <= 0 || frameHeight <= 0) return;
    // 与 Image BoxFit.contain 相同的 letterbox 映射
    final scale = math.min(size.width / frameWidth, size.height / frameHeight);
    final offX = (size.width - frameWidth * scale) / 2;
    final offY = (size.height - frameHeight * scale) / 2;

    for (final f in faces) {
      final r = Rect.fromLTWH(
        offX + f.x * scale,
        offY + f.y * scale,
        f.w * scale,
        f.h * scale,
      );
      final color = f.matched ? const Color(0xFF4CAF50) : const Color(0xFFFFC107);
      canvas.drawRect(
        r,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      // 姓名标签
      final tp = TextPainter(
        text: TextSpan(
          text: f.label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            shadows: const [
              Shadow(color: Colors.black87, blurRadius: 3),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final labelRect = Rect.fromLTWH(
        r.left,
        math.max(0, r.top - tp.height - 2),
        tp.width + 8,
        tp.height + 4,
      );
      canvas.drawRect(labelRect, Paint()..color = color.withValues(alpha: 0.85));
      tp.paint(canvas, Offset(labelRect.left + 4, labelRect.top + 2));
    }
  }

  @override
  bool shouldRepaint(covariant _FaceOverlayPainter oldDelegate) => true;
}
