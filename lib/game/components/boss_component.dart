import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/engine/arena_constants.dart';
import '../../domain/models/stage_models.dart';

/// Renderizado místico del jefe con mahoujin multicapa en Spell Cards y halo dorado (RF-10, MNT-06).
class BossComponent extends Component {
  BossComponent({required this.boss});

  final BossDef boss;

  bool visible = false;
  double x = ArenaConstants.width * 0.5;
  double y = -60.0;
  bool isSpellCard = false;
  double hpRatio = 1.0;
  double hitFlash = 0.0;
  double _animTime = 0.0;

  final Paint _auraPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  final Paint _runeNodePaint = Paint()..style = PaintingStyle.fill;
  final Paint _bodyFill = Paint()
    ..color = const Color(0xFF1A0A18)
    ..style = PaintingStyle.fill;
  final Paint _bodyStroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6;
  final Paint _filigreePaint = Paint()
    ..color = const Color(0xFFE6B86A)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;
  final Paint _corePaint = Paint()..style = PaintingStyle.fill;
  final Paint _hpTrackPaint = Paint()
    ..color = const Color(0x33E6B86A)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  final Paint _hpArcPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.2;
  final Path _path = Path();

  @override
  void update(double dt) {
    _animTime += dt;
    if (hitFlash > 0) {
      hitFlash = math.max(0.0, hitFlash - dt);
    }
  }

  @override
  void render(Canvas canvas) {
    if (!visible) return;

    final primary =
        hitFlash > 0 ? const Color(0xFFFFFFFF) : Color(boss.primaryColorArgb);
    final secondary = Color(boss.secondaryColorArgb);

    // Aura estilo mahoujin Touhou multicapa durante Spell Cards
    if (isSpellCard) {
      final auraR = 56.0 + math.sin(_animTime * 4.0) * 4.0;
      _auraPaint.color = const Color(0x66E6B86A);
      canvas.drawCircle(Offset(x, y), auraR, _auraPaint);
      canvas.drawCircle(Offset(x, y), auraR * 0.84, _auraPaint);

      _auraPaint.color = primary.withValues(alpha: 0.42);
      _drawPolygon(
        canvas,
        x,
        y,
        auraR * 0.92,
        boss.geometrySides,
        _animTime * 0.9,
        _auraPaint,
      );
      _auraPaint.color = secondary.withValues(alpha: 0.36);
      _drawPolygon(
        canvas,
        x,
        y,
        auraR * 0.72,
        boss.geometrySides,
        -_animTime * 1.2,
        _auraPaint,
      );

      // 8 nodos rúnicos orbitando el sello exterior
      _runeNodePaint.color = const Color(0xAAE6B86A);
      for (int i = 0; i < 8; i++) {
        final ang = _animTime * 0.75 + (math.pi * 2 * i) / 8;
        canvas.drawCircle(
          Offset(
            x + math.cos(ang) * auraR * 0.92,
            y + math.sin(ang) * auraR * 0.92,
          ),
          2.6,
          _runeNodePaint,
        );
      }
    }

    // Anillo circular de salud alrededor del jefe
    final hpRect = Rect.fromCircle(
      center: Offset(x, y),
      radius: ArenaConstants.bossRadius + 10.0,
    );
    canvas.drawArc(hpRect, -math.pi / 2, math.pi * 2, false, _hpTrackPaint);
    _hpArcPaint.color = isSpellCard ? const Color(0xFFFF3B5C) : primary;
    canvas.drawArc(
      hpRect,
      -math.pi / 2,
      math.pi * 2 * hpRatio.clamp(0.0, 1.0),
      false,
      _hpArcPaint,
    );

    // Polígono exterior lacado del jefe
    _bodyStroke.color = primary;
    _drawPolygonFilled(
      canvas,
      x,
      y,
      ArenaConstants.bossRadius,
      boss.geometrySides.clamp(3, 12),
      _animTime * 0.85,
    );

    // Filigrana dorada interior contrarrotante
    _filigreePaint.color = secondary;
    _drawPolygon(
      canvas,
      x,
      y,
      ArenaConstants.bossRadius * 0.62,
      boss.geometrySides.clamp(3, 12),
      -_animTime * 1.45,
      _filigreePaint,
    );

    // Núcleo espiritual luminoso
    _corePaint.color = primary.withValues(alpha: 0.88);
    canvas.drawCircle(Offset(x, y), 7.2, _corePaint);
    _corePaint.color = const Color(0xFFFFFFFF);
    canvas.drawCircle(Offset(x, y), 3.6, _corePaint);
  }

  void _drawPolygonFilled(
    Canvas canvas,
    double cx,
    double cy,
    double radius,
    int sides,
    double rotation,
  ) {
    _path.reset();
    for (int i = 0; i < sides; i++) {
      final ang = rotation + (math.pi * 2 * i) / sides;
      final px = cx + math.cos(ang) * radius;
      final py = cy + math.sin(ang) * radius;
      if (i == 0) {
        _path.moveTo(px, py);
      } else {
        _path.lineTo(px, py);
      }
    }
    _path.close();
    canvas.drawPath(_path, _bodyFill);
    canvas.drawPath(_path, _bodyStroke);
  }

  void _drawPolygon(
    Canvas canvas,
    double cx,
    double cy,
    double radius,
    int sides,
    double rotation,
    Paint paint,
  ) {
    _path.reset();
    for (int i = 0; i < sides; i++) {
      final ang = rotation + (math.pi * 2 * i) / sides;
      final px = cx + math.cos(ang) * radius;
      final py = cy + math.sin(ang) * radius;
      if (i == 0) {
        _path.moveTo(px, py);
      } else {
        _path.lineTo(px, py);
      }
    }
    _path.close();
    canvas.drawPath(_path, paint);
  }
}
