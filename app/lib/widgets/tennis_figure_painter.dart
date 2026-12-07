import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:rallyloop/theme/app_colors.dart';

enum FigureRole { coach, player }

/// Joint positions in the painter's 100 x 106 design space, whose top edge is
/// y = 12. The figure faces left; R is the hitting side, nearest the camera.
class _Pose {
  const _Pose({
    required this.head,
    required this.neck,
    required this.shoulderL,
    required this.shoulderR,
    required this.elbowL,
    required this.elbowR,
    required this.handL,
    required this.handR,
    required this.hipL,
    required this.hipR,
    required this.kneeL,
    required this.kneeR,
    required this.ankleL,
    required this.ankleR,
    required this.racketDir,
    this.heelLift = 0,
    this.ball,
  });

  final Offset head, neck, shoulderL, shoulderR, elbowL, elbowR, handL, handR;
  final Offset hipL, hipR, kneeL, kneeR, ankleL, ankleR;

  /// Direction from the grip to the racket tip.
  final Offset racketDir;

  /// Rotation of the near shoe, in radians, when pushing off the toes.
  final double heelLift;
  final Offset? ball;
}

const _ready = _Pose(
  head: Offset(45, 35),
  neck: Offset(48, 42),
  shoulderL: Offset(43, 47),
  shoulderR: Offset(53, 46.5),
  elbowL: Offset(37, 59),
  elbowR: Offset(52, 61),
  handL: Offset(31, 55),
  handR: Offset(39, 63),
  hipL: Offset(50, 70),
  hipR: Offset(56, 70),
  kneeL: Offset(40, 89),
  kneeR: Offset(59, 90),
  ankleL: Offset(42, 108),
  ankleR: Offset(65, 109),
  racketDir: Offset(-0.7, -0.71),
);

const _backswing = _Pose(
  head: Offset(46, 35),
  neck: Offset(49, 42),
  shoulderL: Offset(42, 47),
  shoulderR: Offset(55, 46.5),
  elbowL: Offset(31, 54),
  elbowR: Offset(66, 56),
  handL: Offset(20, 48),
  handR: Offset(77, 48),
  hipL: Offset(50, 70),
  hipR: Offset(57, 70),
  kneeL: Offset(40, 89),
  kneeR: Offset(60, 91),
  ankleL: Offset(38, 108),
  ankleR: Offset(67, 109),
  racketDir: Offset(0.35, -0.94),
);

const _contact = _Pose(
  head: Offset(54, 35),
  neck: Offset(57.5, 42),
  shoulderL: Offset(63, 47),
  shoulderR: Offset(53, 47),
  elbowL: Offset(70, 59),
  elbowR: Offset(43, 58),
  handL: Offset(60, 61),
  handR: Offset(30, 55),
  hipL: Offset(63, 70),
  hipR: Offset(57, 70),
  kneeL: Offset(50, 89),
  kneeR: Offset(66, 91),
  ankleL: Offset(50, 109),
  ankleR: Offset(78, 106),
  racketDir: Offset(-0.8, -0.6),
  heelLift: -0.45,
  ball: Offset(5, 40),
);

const _followThrough = _Pose(
  head: Offset(51, 36),
  neck: Offset(53.5, 43),
  shoulderL: Offset(59, 47),
  shoulderR: Offset(48, 47),
  elbowL: Offset(67, 59),
  elbowR: Offset(34, 41),
  handL: Offset(57, 63),
  handR: Offset(43, 29),
  hipL: Offset(60, 70),
  hipR: Offset(54, 70),
  kneeL: Offset(47, 89),
  kneeR: Offset(63, 91),
  ankleL: Offset(47, 109),
  ankleR: Offset(75, 106),
  racketDir: Offset(0.83, -0.56),
  heelLift: -0.45,
);

/// Draws a tennis player holding a racket, with the tracked pose on top.
class TennisFigurePainter extends CustomPainter {
  const TennisFigurePainter({
    required this.color,
    required this.phase,
    required this.role,
    required this.highlightElbow,
  });

  /// Shirt and racket color.
  final Color color;

  /// 0 ready, 1 backswing, 2 contact, 3 follow-through.
  final int phase;
  final FigureRole role;
  final bool highlightElbow;

  static const _design = Size(100, 106);
  static const _topY = 12.0;
  static const _groundY = 114.0;
  static const _shorts = Color(0xFF475569);
  static const _shoe = Color(0xFFF1F5F9);
  static const _sole = Color(0xFF64748B);

  bool get _isCoach => role == FigureRole.coach;
  Color get _skin => _isCoach ? const Color(0xFFB97A50) : const Color(0xFFE3AE85);
  Color get _hair => _isCoach ? const Color(0xFF8B929C) : const Color(0xFF6B4226);

  static Color _dark(Color c, [double amount = 0.3]) => Color.lerp(c, Colors.black, amount)!;

  static Offset _unit(Offset v) => v / v.distance;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / _design.width, size.height / _design.height);
    final ground = (size.height - _design.height * scale) / 2 + (_groundY - _topY) * scale;
    canvas.drawLine(
      Offset(size.width * 0.06, ground),
      Offset(size.width * 0.94, ground),
      Paint()
        ..color = AppColors.border
        ..strokeWidth = 1.5,
    );

    canvas.save();
    canvas.translate(
      (size.width - _design.width * scale) / 2,
      (size.height - _design.height * scale) / 2,
    );
    canvas.scale(scale);
    canvas.translate(0, -_topY);

    final pose = switch (phase) {
      1 => _backswing,
      2 => _contact,
      3 => _followThrough,
      _ => _ready,
    };

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset((pose.ankleL.dx + pose.ankleR.dx) / 2 - 2, _groundY),
        width: (pose.ankleR.dx - pose.ankleL.dx).abs() + 24,
        height: 4,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );

    // Back to front: far limbs, body, head, then the hitting arm and racket.
    _leg(canvas, pose.hipL, pose.kneeL, pose.ankleL, far: true);
    _arm(canvas, pose.shoulderL, pose.elbowL, pose.handL, far: true);
    _leg(canvas, pose.hipR, pose.kneeR, pose.ankleR, shoeAngle: pose.heelLift);
    _torso(canvas, pose);
    _headAndNeck(canvas, pose);
    _racket(canvas, pose.handR, pose.racketDir);
    _arm(canvas, pose.shoulderR, pose.elbowR, pose.handR);
    if (pose.ball case final ball?) _ball(canvas, ball);
    _trackedPose(canvas, pose);

    if (highlightElbow) {
      canvas.drawCircle(
        pose.elbowR,
        7,
        Paint()
          ..color = AppColors.danger
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    canvas.restore();
  }

  /// A limb segment that tapers from radius [ra] at [a] to [rb] at [b].
  void _limb(Canvas canvas, Offset a, Offset b, double ra, double rb, Color c) {
    final paint = Paint()..color = c;
    final d = _unit(b - a);
    final n = Offset(-d.dy, d.dx);
    final corners = [a + n * ra, b + n * rb, b - n * rb, a - n * ra];
    canvas.drawPath(Path()..addPolygon(corners, true), paint);
    canvas.drawCircle(a, ra, paint);
    canvas.drawCircle(b, rb, paint);
  }

  void _arm(Canvas canvas, Offset shoulder, Offset elbow, Offset hand, {bool far = false}) {
    final skin = far ? _dark(_skin, 0.28) : _skin;
    final shirt = _dark(color, far ? 0.45 : 0.12);
    _limb(canvas, shoulder, elbow, 3.1, 2.4, skin);
    _limb(canvas, elbow, hand, 2.5, 1.6, skin);
    _limb(canvas, shoulder, Offset.lerp(shoulder, elbow, 0.5)!, 3.6, 3.5, shirt);
    canvas.drawCircle(hand, 2.3, Paint()..color = skin);
    if (!far && !_isCoach) {
      // Wristband
      final a = Offset.lerp(elbow, hand, 0.72)!;
      final b = Offset.lerp(elbow, hand, 0.82)!;
      _limb(canvas, a, b, 2.1, 2.1, _shoe);
    }
  }

  void _leg(
    Canvas canvas,
    Offset hip,
    Offset knee,
    Offset ankle, {
    bool far = false,
    double shoeAngle = 0,
  }) {
    final skin = far ? _dark(_skin, 0.28) : _skin;
    final shorts = far ? _dark(_shorts, 0.35) : _shorts;
    final sock = far ? _dark(_shoe, 0.28) : _shoe;
    _limb(canvas, hip, knee, 5, 3.3, skin);
    // Calf: bulges just below the knee, then narrows to the ankle.
    final calf = Offset.lerp(knee, ankle, 0.32)! + const Offset(0.8, 0);
    _limb(canvas, knee, calf, 3.2, 3.2, skin);
    _limb(canvas, calf, ankle, 3.2, 1.8, skin);
    _limb(canvas, Offset.lerp(knee, ankle, 0.8)!, ankle, 2.2, 2.1, sock);
    _limb(canvas, hip, Offset.lerp(hip, knee, 0.62)!, 5.6, 5, shorts);

    canvas.save();
    canvas.translate(ankle.dx, ankle.dy);
    canvas.rotate(shoeAngle);
    final shoe = Path()
      ..moveTo(2.8, -1)
      ..lineTo(3.2, 4)
      ..lineTo(-8, 4)
      ..quadraticBezierTo(-8.6, 1.6, -5.2, 1)
      ..lineTo(-2.2, -1)
      ..close();
    canvas.drawPath(shoe, Paint()..color = sock);
    canvas.drawRRect(
      RRect.fromLTRBR(-8.4, 3.4, 3.5, 5, const Radius.circular(0.8)),
      Paint()..color = far ? _dark(_sole) : _sole,
    );
    canvas.drawLine(
      const Offset(-3.5, 2.4),
      const Offset(1.2, 1),
      Paint()
        ..color = far ? _dark(color, 0.4) : color
        ..strokeWidth = 1,
    );
    canvas.restore();
  }

  void _torso(Canvas canvas, _Pose pose) {
    final shoulderFront = math.min(pose.shoulderL.dx, pose.shoulderR.dx);
    final shoulderBack = math.max(pose.shoulderL.dx, pose.shoulderR.dx);
    final hipFront = math.min(pose.hipL.dx, pose.hipR.dx);
    final hipBack = math.max(pose.hipL.dx, pose.hipR.dx);
    final top = pose.shoulderR.dy;
    final bottom = pose.hipR.dy;
    final waist = top + (bottom - top) * 0.62;

    final shirt = Path()
      ..moveTo(pose.neck.dx - 2.6, pose.neck.dy + 0.4)
      ..quadraticBezierTo(shoulderFront - 2.5, top - 3.6, shoulderFront - 3.6, top + 1)
      ..quadraticBezierTo(shoulderFront - 2.6, waist - 4, hipFront - 4.4, bottom - 1)
      ..lineTo(hipBack + 4.4, bottom - 1)
      ..quadraticBezierTo(shoulderBack + 1.2, waist - 2, shoulderBack + 3.6, top + 1)
      ..quadraticBezierTo(shoulderBack + 2.5, top - 3.6, pose.neck.dx + 2.6, pose.neck.dy + 0.4)
      ..close();

    _limb(canvas, pose.hipL, pose.hipR, 5.6, 5.6, _shorts);
    canvas.drawPath(
      shirt,
      Paint()
        ..shader = LinearGradient(
          colors: [color, _dark(color, 0.38)],
        ).createShader(shirt.getBounds()),
    );
  }

  void _headAndNeck(Canvas canvas, _Pose pose) {
    _limb(canvas, pose.neck, Offset.lerp(pose.neck, pose.head, 0.6)!, 2.7, 2.5, _dark(_skin, 0.15));
    if (_isCoach) {
      // Polo collar
      _limb(
        canvas,
        pose.neck + const Offset(-2.6, 0.6),
        pose.neck + const Offset(2.6, 0.2),
        1.2,
        1.2,
        _shoe,
      );
    }

    canvas.save();
    canvas.translate(pose.head.dx, pose.head.dy);
    final hair = Paint()..color = _hair;
    if (!_isCoach) {
      // Ponytail
      canvas.drawPath(
        Path()
          ..moveTo(4.5, -3.5)
          ..quadraticBezierTo(13, -4, 11.5, 6)
          ..quadraticBezierTo(8.5, 2.5, 4.5, 0.5)
          ..close(),
        hair,
      );
    }

    final face = Path()
      ..moveTo(-4.4, -5)
      ..quadraticBezierTo(-5.8, -3, -5.4, -1.2)
      ..lineTo(-6.7, 1) // nose
      ..lineTo(-5.2, 1.7)
      ..quadraticBezierTo(-5.6, 4.6, -3.9, 6.3) // mouth and chin
      ..quadraticBezierTo(-0.5, 7, 2.6, 3.6)
      ..quadraticBezierTo(6.2, 1, 5.6, -3)
      ..quadraticBezierTo(2, -8.4, -4.4, -5)
      ..close();
    canvas.drawPath(face, Paint()..color = _skin);

    canvas.drawPath(
      Path()
        ..moveTo(-5, -4)
        ..quadraticBezierTo(-4.2, -8, 0.8, -7.7)
        ..quadraticBezierTo(6.8, -7, 6.2, -0.8)
        ..quadraticBezierTo(5.6, 2.6, 3, 4)
        ..quadraticBezierTo(1.6, 1, 1.4, -2.4)
        ..quadraticBezierTo(-2, -3.6, -5, -4)
        ..close(),
      hair,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(1.5, 0.4), width: 2, height: 3),
      Paint()..color = _dark(_skin, 0.12),
    );
    final features = Paint()
      ..color = const Color(0xFF2B1D14)
      ..strokeWidth = 0.6
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(const Offset(-3.7, -0.7), 0.65, features);
    canvas.drawLine(const Offset(-4.7, -2.3), const Offset(-2.8, -2.3), features);
    canvas.drawLine(const Offset(-4.9, 3.6), const Offset(-3.4, 3.5), features);

    if (_isCoach) {
      // Cap with a brim
      canvas.drawPath(
        Path()
          ..moveTo(-5.6, -3.4)
          ..quadraticBezierTo(-5, -8.8, 0.8, -8.5)
          ..quadraticBezierTo(6.6, -8, 6.4, -2.6)
          ..close(),
        Paint()..color = color,
      );
      _limb(canvas, const Offset(-4, -3.5), const Offset(-10, -2.8), 0.9, 0.6, _dark(color));
    } else {
      // Headband
      canvas.drawLine(
        const Offset(-5.1, -3.9),
        const Offset(6.1, -3.2),
        Paint()
          ..color = color
          ..strokeWidth = 1.8,
      );
    }
    canvas.restore();
  }

  void _racket(Canvas canvas, Offset hand, Offset direction) {
    canvas.save();
    canvas.translate(hand.dx, hand.dy);
    // +x runs from the butt cap to the tip.
    canvas.rotate(direction.direction);

    final headRect = Rect.fromCenter(center: const Offset(20, 0), width: 17, height: 13);
    canvas.drawOval(headRect, Paint()..color = Colors.white.withValues(alpha: 0.08));

    canvas.save();
    canvas.clipPath(Path()..addOval(headRect));
    final strings = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..strokeWidth = 0.28;
    for (var x = headRect.left; x <= headRect.right; x += 1.7) {
      canvas.drawLine(Offset(x, headRect.top), Offset(x, headRect.bottom), strings);
    }
    for (var y = headRect.top; y <= headRect.bottom; y += 1.625) {
      canvas.drawLine(Offset(headRect.left, y), Offset(headRect.right, y), strings);
    }
    canvas.restore();

    final frame = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(headRect, frame);
    // Open throat
    canvas.drawPath(
      Path()
        ..moveTo(5, 0)
        ..quadraticBezierTo(9.5, 0.8, 13.6, 4.2)
        ..moveTo(5, 0)
        ..quadraticBezierTo(9.5, -0.8, 13.6, -4.2),
      frame,
    );
    // Frame highlight
    canvas.drawArc(
      headRect,
      -1.2,
      1.4,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5,
    );

    // Wrapped grip
    canvas.drawRRect(
      RRect.fromLTRBR(-3.6, -1.15, 6, 1.15, const Radius.circular(0.8)),
      Paint()..color = const Color(0xFFCBD5E1),
    );
    final wrap = Paint()
      ..color = _sole
      ..strokeWidth = 0.35;
    for (var x = -2.8; x < 5.5; x += 1.4) {
      canvas.drawLine(Offset(x, 1.1), Offset(x + 0.8, -1.1), wrap);
    }
    canvas.restore();
  }

  void _ball(Canvas canvas, Offset center) {
    canvas.drawCircle(center, 2.4, Paint()..color = const Color(0xFFDFFF4F));
    canvas.drawArc(
      Rect.fromCircle(center: center + const Offset(2.4, 0), radius: 2),
      2.1,
      2.1,
      false,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5,
    );
  }

  /// Thin keypoint overlay, so the frame still reads as pose tracking.
  void _trackedPose(Canvas canvas, _Pose pose) {
    final bone = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 0.6;
    final joint = Paint()..color = Colors.white.withValues(alpha: 0.85);
    final chains = [
      [pose.handR, pose.elbowR, pose.shoulderR, pose.hipR, pose.kneeR, pose.ankleR],
      [pose.shoulderR, pose.shoulderL, pose.hipL, pose.kneeL, pose.ankleL],
      [pose.shoulderL, pose.elbowL, pose.handL],
      [pose.hipL, pose.hipR],
    ];
    for (final chain in chains) {
      for (var i = 1; i < chain.length; i++) {
        canvas.drawLine(chain[i - 1], chain[i], bone);
      }
      for (final point in chain) {
        canvas.drawCircle(point, 0.9, joint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant TennisFigurePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.phase != phase ||
        oldDelegate.role != role ||
        oldDelegate.highlightElbow != highlightElbow;
  }
}
