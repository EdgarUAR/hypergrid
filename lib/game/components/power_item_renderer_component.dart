import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/engine/power_item_pool.dart';

/// Renderizado ligero de los ítems coleccionables de Poder (MNT-07).
class PowerItemRendererComponent extends Component {
  PowerItemRendererComponent({required this.pool});

  final PowerItemPool pool;

  final Paint _bgPaint = Paint()
    ..color = const Color(0xFFD9264B)
    ..style = PaintingStyle.fill;
  final Paint _largeBgPaint = Paint()
    ..color = const Color(0xFFFF3B5C)
    ..style = PaintingStyle.fill;
  final Paint _borderPaint = Paint()
    ..color = const Color(0xFFFFE09E)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4;
  final Paint _corePaint = Paint()
    ..color = const Color(0xFFFDF3E0)
    ..style = PaintingStyle.fill;
  final Path _glyphPath = Path();

  @override
  void render(Canvas canvas) {
    if (pool.activeCount == 0) return;
    final slots = pool.slots;
    for (int i = 0; i < slots.length; i++) {
      final s = slots[i];
      if (!s.active) continue;

      final half = s.isLarge ? 7.0 : 5.0;
      final rect = Rect.fromCenter(
        center: Offset(s.x, s.y),
        width: half * 2,
        height: half * 2,
      );
      canvas.drawRect(rect, s.isLarge ? _largeBgPaint : _bgPaint);
      canvas.drawRect(rect, _borderPaint);

      // Rombo interior luminoso
      final rIn = half * 0.52;
      _glyphPath
        ..reset()
        ..moveTo(s.x, s.y - rIn)
        ..lineTo(s.x + rIn, s.y)
        ..lineTo(s.x, s.y + rIn)
        ..lineTo(s.x - rIn, s.y)
        ..close();
      canvas.drawPath(_glyphPath, _corePaint);
    }
  }
}
