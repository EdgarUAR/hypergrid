import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/engine/arena_constants.dart';
import '../../domain/models/stage_models.dart';

/// Renderizado geométrico neón del jefe y su aura de Spell Card (RF-10, RNF-04).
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
  final Paint _bodyFill = Paint()
    ..color = const Color(0xFF0E1428)
    ..style = PaintingStyle.fill;
  final Paint _bodyStroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6;
  final Paint _corePaint = Paint()..style = PaintingStyle.fill;
  final Paint _hpTrackPaint = Paint()
    ..color = const Color(0x33FFFFFF)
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

    // Aura geométrica estilo círculo mágico Touhou durante Spell Cards
    if (isSpellCard) {
      final auraR = 54.0 + math.sin(_animTime * 4.0) * 4.0;
      _auraPaint.color = primary.withValues(alpha: 0.36);
      canvas.drawCircle(Offset(x, y), auraR, _auraPaint);
      _drawPolygon(canvas, x, y, auraR * 0.92, boss.geometrySides, _animTime * 0.9,
          _auraPaint);
      _auraPaint.color = secondary.withValues(alpha: 0.30);
      _drawPolygon(canvas, x, y, auraR * 0.72, boss.geometrySides, -_animTime * 1.2,
          _auraPaint);
    }

    // Anillo circular de salud alrededor del jefe (referencia rápida sin mirar arriba)
    final hpRect = Rect.fromCircle(
      center: Offset(x, y),
      radius: ArenaConstants.bossRadius + 10.0,
    );
    canvas.drawArc(hpRect, -math.pi / 2, math.pi * 2, false, _hpTrackPaint);
    _hpArcPaint.color = isSpellCard ? const Color(0xFFFF3366) : primary;
    canvas.drawArc(
      hpRect,
      -math.pi / 2,
      math.pi * 2 * hpRatio.clamp(0.0, 1.0),
      false,
      _hpArcPaint,
    );

    // Polígono exterior del jefe
    _bodyStroke.color = primary;
    _drawPolygonFilled(
      canvas,
      x,
      y,
      ArenaConstants.bossRadius,
      boss.geometrySides.clamp(3, 12),
      _animTime * 0.85,
    );

    // Polígono interior contrarrotante
    _bodyStroke.color = secondary;
    _drawPolygon(
      canvas,
      x,
      y,
      ArenaConstants.bossRadius * 0.58,
      boss.geometrySides.clamp(3, 12),
      -_animTime * 1.45,
      _bodyStroke,
    );

    // Núcleo energético
    _corePaint.color = primary.withValues(alpha: 0.85);
    canvas.drawCircle(Offset(x, y), 7.0, _corePaint);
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
