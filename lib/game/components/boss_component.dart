import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/services.dart';

import '../../domain/engine/arena_constants.dart';
import '../../domain/models/stage_models.dart';

/// Jefe ilustrado con mahoujin giratorio multicapa estilo Touhou y anillo de salud (RF-10, MNT-07).
class BossComponent extends Component {
  BossComponent({required this.stageNumber, required this.boss});

  final int stageNumber;
  final BossDef boss;

  static const double spellCastDurationSec = 1.45;

  bool visible = false;
  double x = ArenaConstants.width * 0.5;
  double y = -60.0;
  bool isSpellCard = false;
  double hpRatio = 1.0;
  double hitFlash = 0.0;
  double _animTime = 0.0;
  double _spellCastTimer = 0.0;
  ui.Image? _sprite;

  bool get isCastingSpellCard => _spellCastTimer > 0.0;

  void triggerSpellCardAnimation() {
    _spellCastTimer = spellCastDurationSec;
  }

  final ui.Paint _spritePaint = ui.Paint()
    ..filterQuality = ui.FilterQuality.medium;
  final ui.Paint _hitOverlayPaint = ui.Paint()
    ..color = const ui.Color(0x66FFFFFF)
    ..style = ui.PaintingStyle.fill;
  final ui.Paint _auraPaint = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.5;
  final ui.Paint _runeNodePaint = ui.Paint()..style = ui.PaintingStyle.fill;
  final ui.Paint _bodyFill = ui.Paint()
    ..color = const ui.Color(0xFF1A0A18)
    ..style = ui.PaintingStyle.fill;
  final ui.Paint _bodyStroke = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 2.6;
  final ui.Paint _filigreePaint = ui.Paint()
    ..color = const ui.Color(0xFFE6B86A)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.5;
  final ui.Paint _corePaint = ui.Paint()..style = ui.PaintingStyle.fill;
  final ui.Paint _hpTrackPaint = ui.Paint()
    ..color = const ui.Color(0x38E6B86A)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 2.6;
  final ui.Paint _hpArcPaint = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 2.8;
  final ui.Path _path = ui.Path();

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _sprite = await _tryLoadBossSprite(stageNumber);
  }

  @override
  void onRemove() {
    _sprite?.dispose();
    _sprite = null;
    super.onRemove();
  }

  static Future<ui.Image?> _tryLoadBossSprite(int stage) async {
    try {
      final data =
          await rootBundle.load('assets/images/sprites/boss_$stage.png');
      final completer = Completer<ui.Image>();
      ui.decodeImageFromList(data.buffer.asUint8List(), completer.complete);
      return await completer.future;
    } catch (_) {
      return null;
    }
  }

  @override
  void update(double dt) {
    _animTime += dt;
    if (hitFlash > 0) {
      hitFlash = math.max(0.0, hitFlash - dt);
    }
    if (_spellCastTimer > 0) {
      _spellCastTimer = math.max(0.0, _spellCastTimer - dt);
    }
  }

  @override
  void render(ui.Canvas canvas) {
    if (!visible) return;

    final primary = hitFlash > 0
        ? const ui.Color(0xFFFFFFFF)
        : ui.Color(boss.primaryColorArgb);
    final secondary = ui.Color(boss.secondaryColorArgb);
    final castProgress = _spellCastTimer > 0
        ? (1.0 - _spellCastTimer / spellCastDurationSec).clamp(0.0, 1.0)
        : 0.0;
    final castPulse = _spellCastTimer > 0 ? math.sin(castProgress * math.pi) : 0.0;
    final bobY = math.sin(_animTime * 2.5) * 3.0 - castPulse * 6.0;
    final drawY = y + bobY;

    // 1) Mahoujin giratorio estilo Touhou detrás del jefe (con estallido al declarar Spell Card)
    final baseAuraR = isSpellCard
        ? (64.0 + math.sin(_animTime * 4.0) * 4.0)
        : 48.0;
    final auraR = baseAuraR + castPulse * 40.0;
    final outerAlpha = isSpellCard ? (0.58 + castPulse * 0.30).clamp(0.0, 0.92) : 0.24;
    final innerAlpha = isSpellCard ? (0.48 + castPulse * 0.30).clamp(0.0, 0.88) : 0.18;
    final spinBoost = _animTime * (isSpellCard ? 1.05 : 0.8) + castProgress * 4.2;

    if (castPulse > 0.02) {
      _auraPaint.color = const ui.Color(0xFFE6B86A)
          .withValues(alpha: (0.75 * (1.0 - castProgress)).clamp(0.0, 0.75));
      canvas.drawCircle(
        ui.Offset(x, drawY),
        46.0 + castProgress * 125.0,
        _auraPaint,
      );
      _auraPaint.color = primary
          .withValues(alpha: (0.65 * (1.0 - castProgress)).clamp(0.0, 0.65));
      canvas.drawCircle(
        ui.Offset(x, drawY),
        32.0 + castProgress * 90.0,
        _auraPaint,
      );
    }

    _auraPaint.color = const ui.Color(0xFFE6B86A).withValues(alpha: outerAlpha);
    canvas.drawCircle(ui.Offset(x, drawY), auraR, _auraPaint);
    canvas.drawCircle(ui.Offset(x, drawY), auraR * 0.84, _auraPaint);
    if (isSpellCard) {
      canvas.drawCircle(ui.Offset(x, drawY), auraR * 0.64, _auraPaint);
    }

    _auraPaint.color = primary.withValues(alpha: outerAlpha);
    _drawPolygon(
      canvas,
      x,
      drawY,
      auraR * 0.92,
      boss.geometrySides.clamp(4, 12),
      spinBoost,
      _auraPaint,
    );
    _auraPaint.color = secondary.withValues(alpha: innerAlpha);
    _drawPolygon(
      canvas,
      x,
      drawY,
      auraR * 0.72,
      boss.geometrySides.clamp(4, 12),
      -spinBoost * 1.35,
      _auraPaint,
    );

    if (isSpellCard) {
      _runeNodePaint.color = const ui.Color(0xCCE6B86A);
      for (int i = 0; i < 8; i++) {
        final ang = _animTime * 0.65 +
            castProgress * 3.4 +
            (math.pi * 2 * i) / 8;
        final nx = x + math.cos(ang) * auraR * 0.92;
        final ny = drawY + math.sin(ang) * auraR * 0.92;
        canvas.drawCircle(ui.Offset(nx, ny), 5.0 + castPulse * 2.5, _auraPaint);
        canvas.drawCircle(ui.Offset(nx, ny), 2.5 + castPulse * 1.5, _runeNodePaint);
      }
    }

    // 2) Anillo circular de salud alrededor del jefe
    final hpRect = ui.Rect.fromCircle(
      center: ui.Offset(x, drawY),
      radius: ArenaConstants.bossRadius + 16.0,
    );
    canvas.drawArc(hpRect, -math.pi / 2, math.pi * 2, false, _hpTrackPaint);
    _hpArcPaint.color = isSpellCard ? const ui.Color(0xFFFF3B5C) : primary;
    canvas.drawArc(
      hpRect,
      -math.pi / 2,
      math.pi * 2 * hpRatio.clamp(0.0, 1.0),
      false,
      _hpArcPaint,
    );

    // 3) Sprite ilustrado del jefe o respaldo vectorial con pose de carga al declarar Spell Card
    final img = _sprite;
    if (img != null) {
      final drawSize = 74.0 * (1.0 + 0.18 * castPulse);
      if (castPulse > 0.05) {
        _corePaint.color = primary.withValues(alpha: 0.34 * castPulse);
        canvas.drawCircle(ui.Offset(x, drawY), drawSize * 0.54, _corePaint);
      }
      final dst = ui.Rect.fromCenter(
        center: ui.Offset(x, drawY),
        width: drawSize,
        height: drawSize,
      );
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        dst,
        _spritePaint,
      );
      if (hitFlash > 0) {
        canvas.drawCircle(ui.Offset(x, drawY), 22, _hitOverlayPaint);
      }
    } else {
      _bodyStroke.color = primary;
      _drawPolygonFilled(
        canvas,
        x,
        drawY,
        ArenaConstants.bossRadius * (1.0 + 0.16 * castPulse),
        boss.geometrySides.clamp(3, 12),
        _animTime * 0.85 + castProgress * 2.0,
      );
      _filigreePaint.color = secondary;
      _drawPolygon(
        canvas,
        x,
        drawY,
        ArenaConstants.bossRadius * 0.62 * (1.0 + 0.16 * castPulse),
        boss.geometrySides.clamp(3, 12),
        -_animTime * 1.45 - castProgress * 2.5,
        _filigreePaint,
      );
      _corePaint.color = primary.withValues(alpha: 0.88);
      canvas.drawCircle(ui.Offset(x, drawY), 7.2 + castPulse * 3.0, _corePaint);
      _corePaint.color = const ui.Color(0xFFFFFFFF);
      canvas.drawCircle(ui.Offset(x, drawY), 3.6 + castPulse * 1.5, _corePaint);
    }
  }

  void _drawPolygonFilled(
    ui.Canvas canvas,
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
    ui.Canvas canvas,
    double cx,
    double cy,
    double radius,
    int sides,
    double rotation,
    ui.Paint paint,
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
