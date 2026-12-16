import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/engine/arena_constants.dart';

/// Espíritu/talismán del santuario con hitbox visible y anillo dorado de graze en modo focus (MNT-06).
class PlayerComponent extends Component {
  double x = ArenaConstants.playerStartX;
  double y = ArenaConstants.playerStartY;
  bool isFocused = false;
  double invulnerableTimer = 0.0;
  double _animTime = 0.0;

  final Paint _shipFill = Paint()
    ..color = const Color(0xFF1E0C18)
    ..style = PaintingStyle.fill;
  final Paint _wingAccent = Paint()
    ..color = const Color(0xFFD9264B)
    ..style = PaintingStyle.fill;
  final Paint _shipStroke = Paint()
    ..color = const Color(0xFFE6B86A)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;
  final Paint _thrusterPaint = Paint()
    ..color = const Color(0xCCFFD584)
    ..style = PaintingStyle.fill;
  final Paint _orbFillPaint = Paint()
    ..color = const Color(0xCCFFE09E)
    ..style = PaintingStyle.fill;
  final Paint _orbStrokePaint = Paint()
    ..color = const Color(0xFFD9264B)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4;
  final Paint _hitboxOuter = Paint()
    ..color = const Color(0xFFFF2A55)
    ..style = PaintingStyle.fill;
  final Paint _hitboxCore = Paint()
    ..color = const Color(0xFFFFFFFF)
    ..style = PaintingStyle.fill;
  final Paint _grazeRingPaint = Paint()
    ..color = const Color(0xAAE6B86A)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;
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
      // Estela espiritual dorada
      final flameLen = 7.5 + math.sin(_animTime * 28) * 2.5;
      _shipPath
        ..reset()
        ..moveTo(x - 3.6, y + 9)
        ..lineTo(x, y + 10.5 + flameLen)
        ..lineTo(x + 3.6, y + 9)
        ..close();
      canvas.drawPath(_shipPath, _thrusterPaint);

      // Silueta estilizada de talismán/ala del santuario (marfil, laca oscura, carmesí y oro)
      _shipPath
        ..reset()
        ..moveTo(x, y - 14.5)
        ..lineTo(x + 12.0, y + 9.0)
        ..lineTo(x + 4.5, y + 6.5)
        ..lineTo(x, y + 10.8)
        ..lineTo(x - 4.5, y + 6.5)
        ..lineTo(x - 12.0, y + 9.0)
        ..close();

      _shipStroke.color =
          isFocused ? const Color(0xFFFFF7E6) : const Color(0xFFE6B86A);
      canvas.drawPath(_shipPath, _shipFill);

      // Detalle carmesí de la capa/talismán interior
      _shipPath
        ..reset()
        ..moveTo(x, y - 8.5)
        ..lineTo(x + 6.5, y + 6.5)
        ..lineTo(x, y + 4.2)
        ..lineTo(x - 6.5, y + 6.5)
        ..close();
      canvas.drawPath(_shipPath, _wingAccent);

      // Reconstruir borde dorado principal
      _shipPath
        ..reset()
        ..moveTo(x, y - 14.5)
        ..lineTo(x + 12.0, y + 9.0)
        ..lineTo(x + 4.5, y + 6.5)
        ..lineTo(x, y + 10.8)
        ..lineTo(x - 4.5, y + 6.5)
        ..lineTo(x - 12.0, y + 9.0)
        ..close();
      canvas.drawPath(_shipPath, _shipStroke);

      // Orbes yin-yang acompañantes (se cierran al frente en Focus)
      final orbSpreadX = isFocused ? 11.0 : 18.0;
      final orbOffsetY = isFocused ? -10.0 : -1.0;
      for (final side in [-1.0, 1.0]) {
        final ox = x + side * orbSpreadX;
        final oy = y + orbOffsetY + math.sin(_animTime * 6.0 + side) * 1.4;
        canvas.drawCircle(Offset(ox, oy), 3.4, _orbFillPaint);
        canvas.drawCircle(Offset(ox, oy), 3.4, _orbStrokePaint);
      }
    }

    // Anillo dorado rotatorio de graze en modo focus (RN-02, RN-05)
    if (isFocused) {
      _grazeRingPaint.color = const Color(0xBBFFD584);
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
    final hbAlpha = isFocused ? 1.0 : 0.78;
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
