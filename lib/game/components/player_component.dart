import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/engine/arena_constants.dart';

/// Nave del jugador "Vector-01" con hitbox pequeña visible y anillo de graze en modo focus.
class PlayerComponent extends Component {
  double x = ArenaConstants.playerStartX;
  double y = ArenaConstants.playerStartY;
  bool isFocused = false;
  double invulnerableTimer = 0.0;
  double _animTime = 0.0;

  final Paint _shipFill = Paint()
    ..color = const Color(0xFF0E1B33)
    ..style = PaintingStyle.fill;
  final Paint _shipStroke = Paint()
    ..color = const Color(0xFF00F0FF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;
  final Paint _thrusterPaint = Paint()
    ..color = const Color(0xCC38BDF8)
    ..style = PaintingStyle.fill;
  final Paint _hitboxOuter = Paint()
    ..color = const Color(0xFFFF2A55)
    ..style = PaintingStyle.fill;
  final Paint _hitboxCore = Paint()
    ..color = const Color(0xFFFFFFFF)
    ..style = PaintingStyle.fill;
  final Paint _grazeRingPaint = Paint()
    ..color = const Color(0x8800F0FF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4;
  final Path _shipPath = Path();

  bool get isInvulnerable => invulnerableTimer > 0;

  void reset() {
    x = ArenaConstants.playerStartX;
    y = ArenaConstants.playerStartY;
    isFocused = false;
    invulnerableTimer = 0.0;
  }

  @override
  void update(double dt) {
    _animTime += dt;
    if (invulnerableTimer > 0) {
      invulnerableTimer = math.max(0.0, invulnerableTimer - dt);
    }
  }

  @override
  void render(Canvas canvas) {
    // Parpadeo legible durante invulnerabilidad (P-02)
    final blinkHidden =
        invulnerableTimer > 0 && ((_animTime * 18).floor().isEven);

    if (!blinkHidden) {
      // Estela de propulsor
      final flameLen = 7.0 + math.sin(_animTime * 28) * 2.5;
      _shipPath
        ..reset()
        ..moveTo(x - 3.5, y + 9)
        ..lineTo(x, y + 10 + flameLen)
        ..lineTo(x + 3.5, y + 9)
        ..close();
      canvas.drawPath(_shipPath, _thrusterPaint);

      // Silueta geométrica delta Vector-01
      _shipPath
        ..reset()
        ..moveTo(x, y - 14)
        ..lineTo(x + 11.5, y + 9.5)
        ..lineTo(x + 3.5, y + 6.5)
        ..lineTo(x, y + 10.5)
        ..lineTo(x - 3.5, y + 6.5)
        ..lineTo(x - 11.5, y + 9.5)
        ..close();

      _shipStroke.color =
          isFocused ? const Color(0xFFFFFFFF) : const Color(0xFF00F0FF);
      canvas.drawPath(_shipPath, _shipFill);
      canvas.drawPath(_shipPath, _shipStroke);
    }

    // Anillo de graze rotatorio en modo focus (RN-02, RN-05)
    if (isFocused) {
      _grazeRingPaint.color = const Color(0x9900F0FF);
      const r = ArenaConstants.playerGrazeRadius;
      const segments = 12;
      final baseAng = _animTime * 2.4;
      for (int i = 0; i < segments; i++) {
        final start = baseAng + (math.pi * 2 * i) / segments;
        canvas.drawArc(
          Rect.fromCircle(center: Offset(x, y), radius: r),
          start,
          0.26,
          false,
          _grazeRingPaint,
        );
      }
    }

    // Hitbox pequeña siempre visible; más intensa en focus (RF-07, RNF-04)
    final hbAlpha = isFocused ? 1.0 : 0.72;
    _hitboxOuter.color = const Color(0xFFFF2A55).withValues(alpha: hbAlpha);
    _hitboxCore.color = const Color(0xFFFFFFFF).withValues(alpha: hbAlpha);
    final outerR = isFocused
        ? ArenaConstants.playerHitboxRadius * 1.45
        : ArenaConstants.playerHitboxRadius * 1.15;
    canvas.drawCircle(Offset(x, y), outerR, _hitboxOuter);
    canvas.drawCircle(
      Offset(x, y),
      ArenaConstants.playerHitboxRadius * 0.72,
      _hitboxCore,
    );
  }
}
