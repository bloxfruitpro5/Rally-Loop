import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rallyloop/models/pose_analysis.dart';
import 'package:rallyloop/theme/app_colors.dart';

/// Draws the detected skeleton over a video of the same size.
class PoseOverlayPainter extends CustomPainter {
  PoseOverlayPainter({required this.analysis, required this.position}) : super(repaint: position);

  final PoseAnalysis analysis;
  final ValueListenable<Duration> position;

  /// Pairs of MediaPipe landmark indexes, face left out to keep it readable.
  static const bones = [
    (11, 12), (11, 23), (12, 24), (23, 24), // torso
    (11, 13), (13, 15), (12, 14), (14, 16), // arms
    (15, 19), (16, 20), // hands
    (23, 25), (25, 27), (24, 26), (26, 28), // legs
    (27, 29), (29, 31), (27, 31), (28, 30), (30, 32), (28, 32), // feet
  ];

  static const _joints = [0, 11, 12, 13, 14, 15, 16, 23, 24, 25, 26, 27, 28];

  /// Points below this are MediaPipe's guess at a hidden body part.
  static const visibleThreshold = 0.5;

  @override
  void paint(Canvas canvas, Size size) {
    final points = analysis.sampleAt(position.value)?.landmarks;
    if (points == null) return;

    final stroke = (size.shortestSide * 0.009).clamp(2.0, 5.0);
    Offset at(int i) => Offset(points[i].x * size.width, points[i].y * size.height);
    double opacity(double visibility) => visibility >= visibleThreshold ? 1 : 0.25;

    canvas.clipRect(Offset.zero & size);
    for (final (a, b) in bones) {
      final seen = points[a].visibility < points[b].visibility
          ? points[a].visibility
          : points[b].visibility;
      canvas.drawLine(
        at(a),
        at(b),
        Paint()
          ..color = AppColors.accent.withValues(alpha: opacity(seen))
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
    }
    for (final i in _joints) {
      canvas.drawCircle(
        at(i),
        stroke * 1.3,
        Paint()
          ..color = AppColors.textPrimary.withValues(alpha: opacity(points[i].visibility)),
      );
    }
  }

  @override
  bool shouldRepaint(PoseOverlayPainter oldDelegate) =>
      oldDelegate.analysis != analysis || oldDelegate.position != position;
}
