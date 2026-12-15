import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/engine/arena_constants.dart';

/// Fondo oscuro Cyber-Danmaku con retícula Hypergrid animada de bajo contraste (RNF-04).
class GridBackgroundComponent extends Component {
  GridBackgroundComponent({required this.themeColorArgb});

  int themeColorArgb;
  bool spellCardActive = false;

  double _scrollY = 0.0;
  double _pulseTime = 0.0;

  final Paint _bgPaint = Paint()..color = const Color(0xFF060913);
  final Paint _gridPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;
  final Paint _accentPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;

  @override
  void update(double dt) {
    final scrollSpeed = spellCardActive ? 86.0 : 48.0;
    _scrollY = (_scrollY + scrollSpeed * dt) % 36.0;
    _pulseTime += dt;
  }

  @override
  void render(Canvas canvas) {
    const w = ArenaConstants.width;
    const h = ArenaConstants.height;

    canvas.drawRect(const Rect.fromLTWH(0, 0, w, h), _bgPaint);

    final theme = Color(themeColorArgb);
    final baseAlpha = spellCardActive
        ? (0.14 + 0.04 * math.sin(_pulseTime * 3.0))
        : 0.11;

    _gridPaint.color = theme.withValues(alpha: baseAlpha);

    // Líneas verticales con ligera perspectiva
    const cols = 10;
    const colStep = w / cols;
    for (int i = 0; i <= cols; i++) {
      final x = i * colStep;
      canvas.drawLine(Offset(x, 0), Offset(x, h), _gridPaint);
    }

    // Líneas horizontales desplazándose hacia abajo
    const rowStep = 36.0;
    for (double y = _scrollY - rowStep; y < h + rowStep; y += rowStep) {
      canvas.drawLine(Offset(0, y), Offset(w, y), _gridPaint);
    }

    // Anillo sutil central durante Spell Card sin competir con balas
    if (spellCardActive) {
      _accentPaint.color = theme.withValues(alpha: 0.12);
      final r = 110.0 + 14.0 * math.sin(_pulseTime * 2.0);
      canvas.drawCircle(const Offset(w * 0.5, 165), r, _accentPaint);
    }

    // Marco perimetral sutil de la arena
    _accentPaint.color = theme.withValues(alpha: 0.25);
    canvas.drawRect(const Rect.fromLTWH(1, 1, w - 2, h - 2), _accentPaint);
  }
}
