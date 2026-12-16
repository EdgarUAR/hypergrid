import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/services.dart';

import '../../domain/engine/arena_constants.dart';

class _Petal {
  _Petal(this.x, this.y, this.vy, this.vx, this.angle, this.spin, this.size);

  double x;
  double y;
  final double vy;
  final double vx;
  double angle;
  final double spin;
  final double size;
}

/// Fondo ilustrado por acto con velo de contraste (~47% / ~58%), mahoujin lateral y pétalos (MNT-07).
class GridBackgroundComponent extends Component {
  GridBackgroundComponent({
    required this.stageNumber,
    required this.themeColorArgb,
  }) : _petals = List<_Petal>.generate(12, (i) {
          final px = ((i * 73) % 340) + 10.0;
          final py = ((i * 119) % 620).toDouble();
          return _Petal(
            px,
            py,
            26.0 + (i % 4) * 9.0,
            -8.0 + (i % 3) * 7.0,
            i * 0.6,
            1.1 + (i % 3) * 0.5,
            3.6 + (i % 3) * 1.1,
          );
        }, growable: false);

  final int stageNumber;
  int themeColorArgb;
  bool spellCardActive = false;

  double _scrollY = 0.0;
  double _pulseTime = 0.0;
  double _spellFlashTimer = 0.0;
  ui.Image? _bgImage;

  void triggerSpellCardFlash() {
    _spellFlashTimer = 0.90;
  }

  final List<_Petal> _petals;

  final ui.Paint _bgFallbackPaint = ui.Paint()
    ..shader = ui.Gradient.linear(
      const ui.Offset(0, 0),
      const ui.Offset(0, ArenaConstants.height),
      const [
        ui.Color(0xFF1A0816),
        ui.Color(0xFF0E0510),
        ui.Color(0xFF08040B),
      ],
      const [0.0, 0.45, 1.0],
    );

  final ui.Paint _imagePaint = ui.Paint()
    ..filterQuality = ui.FilterQuality.medium;

  // Velo oscuro para garantizar legibilidad de hasta 1100 balas (MNT-07, MNT-14)
  final ui.Paint _veilNormalPaint = ui.Paint()
    ..color = const ui.Color(0x7807030A);
  final ui.Paint _veilSpellPaint = ui.Paint()
    ..color = const ui.Color(0xAA08020E);
  final ui.Paint _spellFlashPaint = ui.Paint()..style = ui.PaintingStyle.fill;

  final ui.Paint _gridPaint = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 0.8;

  final ui.Paint _petalPaint = ui.Paint()
    ..color = const ui.Color(0x36FFB6C8)
    ..style = ui.PaintingStyle.fill;

  final ui.Paint _accentPaint = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.3;

  final ui.Path _octPath = ui.Path();

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _bgImage = await _tryLoadStageImage(stageNumber);
  }

  @override
  void onRemove() {
    _bgImage?.dispose();
    _bgImage = null;
    super.onRemove();
  }

  static Future<ui.Image?> _tryLoadStageImage(int stage) async {
    try {
      final data =
          await rootBundle.load('assets/images/stages/stage_${stage}_bg.jpg');
      final completer = Completer<ui.Image>();
      ui.decodeImageFromList(data.buffer.asUint8List(), completer.complete);
      return await completer.future;
    } catch (_) {
      return null;
    }
  }

  @override
  void update(double dt) {
    final scrollSpeed = spellCardActive ? 74.0 : 40.0;
    _scrollY = (_scrollY + scrollSpeed * dt) % 36.0;
    _pulseTime += dt;
    if (_spellFlashTimer > 0) {
      _spellFlashTimer = math.max(0.0, _spellFlashTimer - dt);
    }

    for (final p in _petals) {
      p.y += p.vy * dt * (spellCardActive ? 1.35 : 1.0);
      p.x += (p.vx + math.sin(_pulseTime * 1.5 + p.spin) * 6.0) * dt;
      p.angle += p.spin * dt;
      if (p.y > ArenaConstants.height + 12) {
        p.y = -12.0;
      }
      if (p.x < -10) p.x += ArenaConstants.width + 20;
      if (p.x > ArenaConstants.width + 10) p.x -= ArenaConstants.width + 20;
    }
  }

  @override
  void render(ui.Canvas canvas) {
    const w = ArenaConstants.width;
    const h = ArenaConstants.height;

    final img = _bgImage;
    if (img != null) {
      // Pintar fondo ilustrado cubriendo la arena con ligera respiración vertical
      final srcW = img.width.toDouble();
      final srcH = img.height.toDouble();
      final scale = math.max(w / srcW, (h + 24.0) / srcH);
      final dw = srcW * scale;
      final dh = srcH * scale;
      final panY = math.sin(_pulseTime * 0.25) * 9.0;
      final dstRect = ui.Rect.fromLTWH(
        (w - dw) * 0.5,
        (h - dh) * 0.5 + panY,
        dw,
        dh,
      );
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, srcW, srcH),
        dstRect,
        _imagePaint,
      );
      // Velo oscuro protector de legibilidad de proyectiles
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, w, h),
        spellCardActive ? _veilSpellPaint : _veilNormalPaint,
      );
    } else {
      canvas.drawRect(const ui.Rect.fromLTWH(0, 0, w, h), _bgFallbackPaint);
    }

    final theme = ui.Color(themeColorArgb);
    final gridAlpha = spellCardActive
        ? (0.08 + 0.025 * math.sin(_pulseTime * 3.0))
        : 0.05;
    _gridPaint.color = theme.withValues(alpha: gridAlpha);

    const cols = 9;
    const colStep = w / cols;
    for (int i = 1; i < cols; i++) {
      final x = i * colStep;
      canvas.drawLine(ui.Offset(x, 0), ui.Offset(x, h), _gridPaint);
    }
    const rowStep = 36.0;
    for (double y = _scrollY - rowStep; y < h + rowStep; y += rowStep) {
      canvas.drawLine(ui.Offset(0, y), ui.Offset(w, y), _gridPaint);
    }

    if (spellCardActive) {
      _gridPaint.color = theme.withValues(alpha: 0.10);
      final shift = (_pulseTime * 42.0) % 72.0;
      for (double d = -h; d < w + h; d += 72.0) {
        canvas.drawLine(
          ui.Offset(d + shift, 0),
          ui.Offset(d + shift - 140, h),
          _gridPaint,
        );
      }
    }

    if (_spellFlashTimer > 0) {
      final flashAlpha = (_spellFlashTimer / 0.90).clamp(0.0, 1.0) * 0.28;
      _spellFlashPaint.color = theme.withValues(alpha: flashAlpha);
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, w, h * 0.45),
        _spellFlashPaint,
      );
    }

    // Círculos mágicos laterales discretos estilo Touhou
    _drawSideMahoujin(
      canvas,
      const ui.Offset(22, 305),
      64,
      _pulseTime * 0.35,
      theme.withValues(alpha: spellCardActive ? 0.24 : 0.12),
    );
    _drawSideMahoujin(
      canvas,
      const ui.Offset(w - 18, 430),
      72,
      -_pulseTime * 0.30,
      const ui.Color(0xFFE6B86A).withValues(alpha: spellCardActive ? 0.24 : 0.11),
    );

    // Pétalos de cerezo o brasas cayendo
    _petalPaint.color = stageNumber == 2
        ? const ui.Color(0x44FFBA52)
        : stageNumber == 3
            ? const ui.Color(0x3D6EE7B7)
            : const ui.Color(0x36FFB6C8);
    for (final p in _petals) {
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.angle);
      canvas.drawOval(
        ui.Rect.fromLTWH(-p.size, -p.size * 0.45, p.size * 2, p.size * 0.9),
        _petalPaint,
      );
      canvas.restore();
    }

    // Marco perimetral dorado sutil del santuario
    _accentPaint.color = const ui.Color(0x44E6B86A);
    canvas.drawRect(const ui.Rect.fromLTWH(1, 1, w - 2, h - 2), _accentPaint);
  }

  void _drawSideMahoujin(
    ui.Canvas canvas,
    ui.Offset c,
    double radius,
    double rot,
    ui.Color color,
  ) {
    _accentPaint.color = color;
    canvas.drawCircle(c, radius, _accentPaint);
    canvas.drawCircle(c, radius * 0.78, _accentPaint);
    _drawSquare(canvas, c, radius * 0.84, rot, _accentPaint);
    _drawSquare(canvas, c, radius * 0.84, rot + math.pi / 4, _accentPaint);
  }

  void _drawSquare(
    ui.Canvas canvas,
    ui.Offset c,
    double radius,
    double rot,
    ui.Paint paint,
  ) {
    _octPath.reset();
    for (int i = 0; i < 4; i++) {
      final a = rot + (math.pi * 0.5 * i);
      final px = c.dx + math.cos(a) * radius;
      final py = c.dy + math.sin(a) * radius;
      if (i == 0) {
        _octPath.moveTo(px, py);
      } else {
        _octPath.lineTo(px, py);
      }
    }
    _octPath.close();
    canvas.drawPath(_octPath, paint);
  }
}
