import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';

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

/// Fondo nocturno Crimson Shrine con retícula sagrada, pétalos de cerezo y mahoujin tenue (MNT-06, RNF-04).
class GridBackgroundComponent extends Component {
  GridBackgroundComponent({required this.themeColorArgb})
      : _petals = List<_Petal>.generate(12, (i) {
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

  int themeColorArgb;
  bool spellCardActive = false;

  double _scrollY = 0.0;
  double _pulseTime = 0.0;

  final List<_Petal> _petals;

  final ui.Paint _bgPaint = ui.Paint()
    ..shader = ui.Gradient.linear(
      const ui.Offset(0, 0),
      const ui.Offset(0, ArenaConstants.height),
      const [
        ui.Color(0xFF160713),
        ui.Color(0xFF0D0510),
        ui.Color(0xFF08040B),
      ],
      const [0.0, 0.45, 1.0],
    );

  final ui.Paint _moonGlowPaint = ui.Paint()
    ..color = const ui.Color(0x12D9264B)
    ..style = ui.PaintingStyle.fill;

  final ui.Paint _gridPaint = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 0.9;

  final ui.Paint _petalPaint = ui.Paint()
    ..color = const ui.Color(0x24FFB6C8)
    ..style = ui.PaintingStyle.fill;

  final ui.Paint _accentPaint = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.3;

  final ui.Path _octPath = ui.Path();

  @override
  void update(double dt) {
    final scrollSpeed = spellCardActive ? 78.0 : 42.0;
    _scrollY = (_scrollY + scrollSpeed * dt) % 36.0;
    _pulseTime += dt;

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

    // 1) Degradado nocturno oscuro (~70 % contraste para máxima legibilidad de balas)
    canvas.drawRect(const ui.Rect.fromLTWH(0, 0, w, h), _bgPaint);

    // 2) Halo lunar carmesí muy tenue en zona alta
    canvas.drawCircle(
      const ui.Offset(w * 0.5, 130),
      150,
      _moonGlowPaint,
    );

    final theme = ui.Color(themeColorArgb);
    final baseAlpha = spellCardActive
        ? (0.11 + 0.03 * math.sin(_pulseTime * 3.0))
        : 0.08;

    _gridPaint.color = theme.withValues(alpha: baseAlpha);

    // 3) Retícula sagrada de bajo contraste
    const cols = 10;
    const colStep = w / cols;
    for (int i = 0; i <= cols; i++) {
      final x = i * colStep;
      canvas.drawLine(ui.Offset(x, 0), ui.Offset(x, h), _gridPaint);
    }

    const rowStep = 36.0;
    for (double y = _scrollY - rowStep; y < h + rowStep; y += rowStep) {
      canvas.drawLine(ui.Offset(0, y), ui.Offset(w, y), _gridPaint);
    }

    // 4) Pétalos de cerezo suaves descendiendo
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

    // 5) Mahoujin tenue tras el jefe durante Spell Card (sin competir con balas)
    if (spellCardActive) {
      const center = ui.Offset(w * 0.5, 155);
      final r = 112.0 + 10.0 * math.sin(_pulseTime * 2.0);
      _accentPaint.color = theme.withValues(alpha: 0.13);
      canvas.drawCircle(center, r, _accentPaint);
      canvas.drawCircle(center, r * 0.78, _accentPaint);

      _accentPaint.color = const ui.Color(0x22E6B86A);
      _drawSquare(canvas, center, r * 0.85, _pulseTime * 0.5, _accentPaint);
      _drawSquare(
        canvas,
        center,
        r * 0.85,
        -_pulseTime * 0.5 + math.pi / 4,
        _accentPaint,
      );
    }

    // 6) Marco perimetral dorado tenue del santuario
    _accentPaint.color = const ui.Color(0x44E6B86A);
    canvas.drawRect(const ui.Rect.fromLTWH(1, 1, w - 2, h - 2), _accentPaint);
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
