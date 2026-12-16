import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/services.dart';

import '../../domain/engine/arena_constants.dart';
import '../../domain/models/playable_character.dart';

/// Protagonista seleccionada vista desde atrás con hitbox brillante y anillo de graze (MNT-07, MNT-15).
class PlayerComponent extends Component {
  PlayerComponent({this.character = PlayableCharacter.rei});

  final PlayableCharacter character;
  double x = ArenaConstants.playerStartX;
  double y = ArenaConstants.playerStartY;
  bool isFocused = false;
  double invulnerableTimer = 0.0;
  double tilt = 0.0;
  double _animTime = 0.0;
  ui.Image? _sprite;

  final ui.Paint _spritePaint = ui.Paint()
    ..filterQuality = ui.FilterQuality.medium;
  final ui.Paint _shipFill = ui.Paint()
    ..color = const ui.Color(0xFF1E0C18)
    ..style = ui.PaintingStyle.fill;
  final ui.Paint _wingAccent = ui.Paint()
    ..color = const ui.Color(0xFFD9264B)
    ..style = ui.PaintingStyle.fill;
  final ui.Paint _shipStroke = ui.Paint()
    ..color = const ui.Color(0xFFE6B86A)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 2.0;
  final ui.Paint _thrusterPaint = ui.Paint()
    ..color = const ui.Color(0x88FFD584)
    ..style = ui.PaintingStyle.fill;
  final ui.Paint _orbFillPaint = ui.Paint()
    ..color = const ui.Color(0xCC7DD3FC)
    ..style = ui.PaintingStyle.fill;
  final ui.Paint _orbStrokePaint = ui.Paint()
    ..color = const ui.Color(0xFFE6B86A)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.3;
  final ui.Paint _hitboxGlow = ui.Paint()
    ..color = const ui.Color(0x66FF2A55)
    ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4.0);
  final ui.Paint _hitboxOuter = ui.Paint()
    ..color = const ui.Color(0xFFFF2A55)
    ..style = ui.PaintingStyle.fill;
  final ui.Paint _hitboxCore = ui.Paint()
    ..color = const ui.Color(0xFFFFFFFF)
    ..style = ui.PaintingStyle.fill;
  final ui.Paint _grazeRingPaint = ui.Paint()
    ..color = const ui.Color(0xAAE6B86A)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.6;
  final ui.Path _shipPath = ui.Path();

  bool get isInvulnerable => invulnerableTimer > 0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _orbFillPaint.color =
        ui.Color(character.secondaryColorArgb).withValues(alpha: 0.85);
    _wingAccent.color = ui.Color(character.primaryColorArgb);
    _sprite = await _tryLoadPlayerSprite(character.spriteAsset);
  }

  @override
  void onRemove() {
    _sprite?.dispose();
    _sprite = null;
    super.onRemove();
  }

  static Future<ui.Image?> _tryLoadPlayerSprite(String assetPath) async {
    try {
      final data = await rootBundle.load(assetPath);
      final completer = Completer<ui.Image>();
      ui.decodeImageFromList(data.buffer.asUint8List(), completer.complete);
      return await completer.future;
    } catch (_) {
      return null;
    }
  }

  void applyTiltFromDelta(double dx) {
    tilt = (tilt + dx * 0.015).clamp(-0.22, 0.22);
  }

  void reset() {
    x = ArenaConstants.playerStartX;
    y = ArenaConstants.playerStartY;
    isFocused = false;
    invulnerableTimer = 0.0;
    tilt = 0.0;
  }

  @override
  void update(double dt) {
    _animTime += dt;
    tilt *= math.pow(0.05, dt).toDouble();
    if (tilt.abs() < 0.002) tilt = 0.0;
    if (invulnerableTimer > 0) {
      invulnerableTimer = math.max(0.0, invulnerableTimer - dt);
    }
  }

  @override
  void render(ui.Canvas canvas) {
    final blinkHidden =
        invulnerableTimer > 0 && ((_animTime * 18).floor().isEven);

    if (!blinkHidden) {
      final img = _sprite;
      if (img != null) {
        final bobY = math.sin(_animTime * 4.5) * 1.5;
        canvas.save();
        canvas.translate(x, y + bobY);
        canvas.rotate(tilt);

        const drawW = 46.0;
        const drawH = 46.0;
        canvas.drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          const ui.Rect.fromLTWH(-drawW * 0.5, -drawH * 0.48, drawW, drawH),
          _spritePaint,
        );
        canvas.restore();
      } else {
        // Respaldo vectorial limpio si no hay assets cargados (p. ej. pruebas unitarias)
        final flameLen = 7.5 + math.sin(_animTime * 28) * 2.5;
        _shipPath
          ..reset()
          ..moveTo(x - 3.6, y + 9)
          ..lineTo(x, y + 10.5 + flameLen)
          ..lineTo(x + 3.6, y + 9)
          ..close();
        canvas.drawPath(_shipPath, _thrusterPaint);

        _shipPath
          ..reset()
          ..moveTo(x, y - 14.5)
          ..lineTo(x + 12.0, y + 9.0)
          ..lineTo(x + 4.5, y + 6.5)
          ..lineTo(x, y + 10.8)
          ..lineTo(x - 4.5, y + 6.5)
          ..lineTo(x - 12.0, y + 9.0)
          ..close();
        _shipStroke.color = isFocused
            ? const ui.Color(0xFFFFF7E6)
            : const ui.Color(0xFFE6B86A);
        canvas.drawPath(_shipPath, _shipFill);
        canvas.drawPath(_shipPath, _shipStroke);
        _shipPath
          ..reset()
          ..moveTo(x, y - 8.5)
          ..lineTo(x + 6.5, y + 6.5)
          ..lineTo(x, y + 4.2)
          ..lineTo(x - 6.5, y + 6.5)
          ..close();
        canvas.drawPath(_shipPath, _wingAccent);
      }

      // Cristales acompañantes celestes-dorados (se cierran en Focus como en el mockup)
      final orbSpreadX = isFocused ? 13.0 : 22.0;
      final orbOffsetY = isFocused ? -14.0 : -3.0;
      for (final side in [-1.0, 1.0]) {
        final ox = x + side * orbSpreadX;
        final oy = y + orbOffsetY + math.sin(_animTime * 6.0 + side) * 1.4;
        _shipPath
          ..reset()
          ..moveTo(ox, oy - 4.5)
          ..lineTo(ox + 3.2, oy)
          ..lineTo(ox, oy + 4.5)
          ..lineTo(ox - 3.2, oy)
          ..close();
        canvas.drawPath(_shipPath, _orbFillPaint);
        canvas.drawPath(_shipPath, _orbStrokePaint);
      }
    }

    // Anillo dorado rotatorio de graze en modo focus (RN-02, RN-05)
    if (isFocused) {
      _grazeRingPaint.color = const ui.Color(0xCCFFD584);
      const r = ArenaConstants.playerGrazeRadius;
      const segments = 12;
      final baseAng = _animTime * 2.4;
      for (int i = 0; i < segments; i++) {
        final start = baseAng + (math.pi * 2 * i) / segments;
        canvas.drawArc(
          ui.Rect.fromCircle(center: ui.Offset(x, y), radius: r),
          start,
          0.26,
          false,
          _grazeRingPaint,
        );
      }
    }

    // Hitbox pequeña siempre visible por encima del sprite (RF-07, RNF-04)
    final hbAlpha = isFocused ? 1.0 : 0.85;
    _hitboxGlow.color = const ui.Color(0xAAFF2A55).withValues(alpha: hbAlpha);
    _hitboxOuter.color = const ui.Color(0xFFFF2A55).withValues(alpha: hbAlpha);
    _hitboxCore.color = const ui.Color(0xFFFFFFFF).withValues(alpha: hbAlpha);
    final outerR = isFocused
        ? ArenaConstants.playerHitboxRadius * 1.55
        : ArenaConstants.playerHitboxRadius * 1.25;
    canvas.drawCircle(ui.Offset(x, y), outerR + 1.8, _hitboxGlow);
    canvas.drawCircle(ui.Offset(x, y), outerR, _hitboxOuter);
    canvas.drawCircle(
      ui.Offset(x, y),
      ArenaConstants.playerHitboxRadius * 0.72,
      _hitboxCore,
    );
  }
}
