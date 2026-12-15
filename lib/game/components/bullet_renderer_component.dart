import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/engine/bullet_pool.dart';
import '../../domain/models/stage_models.dart';

/// Renderizado en lote de todos los proyectiles del jugador y enemigos (D-02, RNF-01, RNF-04).
/// Evita `MaskFilter.blur` por bala y reutiliza objetos `Paint` y `Path`.
class BulletRendererComponent extends Component {
  BulletRendererComponent({
    required this.playerBullets,
    required this.enemyBullets,
  });

  final BulletPool playerBullets;
  final BulletPool enemyBullets;

  final Paint _playerOuterPaint = Paint()
    ..color = const Color(0x6600F0FF)
    ..style = PaintingStyle.fill;
  final Paint _playerCorePaint = Paint()
    ..color = const Color(0x88FFFFFF)
    ..style = PaintingStyle.fill;

  final Paint _haloPaint = Paint()..style = PaintingStyle.fill;
  final Paint _outerPaint = Paint()..style = PaintingStyle.fill;
  final Paint _ringStrokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2;
  final Paint _corePaint = Paint()
    ..color = const Color(0xFFFFFFFF)
    ..style = PaintingStyle.fill;
  final Path _polyPath = Path();

  @override
  void render(Canvas canvas) {
    _renderPlayerBullets(canvas);
    _renderEnemyBullets(canvas);
  }

  void _renderPlayerBullets(Canvas canvas) {
    if (playerBullets.activeCount == 0) return;
    final slots = playerBullets.slots;
    for (int i = 0; i < playerBullets.capacity; i++) {
      final b = slots[i];
      if (!b.active) continue;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(b.x, b.y), width: 4.5, height: 14.0),
          const Radius.circular(2.5),
        ),
        _playerOuterPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(b.x, b.y), width: 2.0, height: 10.0),
          const Radius.circular(1.0),
        ),
        _playerCorePaint,
      );
    }
  }

  void _renderEnemyBullets(Canvas canvas) {
    if (enemyBullets.activeCount == 0) return;
    final slots = enemyBullets.slots;

    for (int i = 0; i < enemyBullets.capacity; i++) {
      final b = slots[i];
      if (!b.active) continue;

      final color = Color(b.colorArgb);
      final r = b.radius;

      switch (b.shape) {
        case BulletShape.orb:
          _haloPaint.color = color.withValues(alpha: 0.28);
          canvas.drawCircle(Offset(b.x, b.y), r * 1.48, _haloPaint);
          _outerPaint.color = color;
          canvas.drawCircle(Offset(b.x, b.y), r, _outerPaint);
          canvas.drawCircle(Offset(b.x, b.y), r * 0.56, _corePaint);

        case BulletShape.ring:
          _haloPaint.color = color.withValues(alpha: 0.22);
          canvas.drawCircle(Offset(b.x, b.y), r * 1.45, _haloPaint);
          _ringStrokePaint
            ..color = color
            ..strokeWidth = 2.4;
          canvas.drawCircle(Offset(b.x, b.y), r * 0.95, _ringStrokePaint);
          _ringStrokePaint
            ..color = const Color(0xFFFFFFFF)
            ..strokeWidth = 1.0;
          canvas.drawCircle(Offset(b.x, b.y), r * 0.95, _ringStrokePaint);

        case BulletShape.diamond:
          final d = r * 1.35;
          _polyPath
            ..reset()
            ..moveTo(b.x, b.y - d)
            ..lineTo(b.x + d * 0.78, b.y)
            ..lineTo(b.x, b.y + d)
            ..lineTo(b.x - d * 0.78, b.y)
            ..close();
          _outerPaint.color = color;
          canvas.drawPath(_polyPath, _outerPaint);
          final c = d * 0.52;
          _polyPath
            ..reset()
            ..moveTo(b.x, b.y - c)
            ..lineTo(b.x + c * 0.72, b.y)
            ..lineTo(b.x, b.y + c)
            ..lineTo(b.x - c * 0.72, b.y)
            ..close();
          canvas.drawPath(_polyPath, _corePaint);

        case BulletShape.needle:
          final ang = b.angle;
          final cosA = math.cos(ang);
          final sinA = math.sin(ang);
          final len = r * 2.1;
          final wid = r * 0.62;
          _polyPath
            ..reset()
            ..moveTo(b.x + cosA * len, b.y + sinA * len)
            ..lineTo(b.x - sinA * wid, b.y + cosA * wid)
            ..lineTo(b.x - cosA * (len * 0.75), b.y - sinA * (len * 0.75))
            ..lineTo(b.x + sinA * wid, b.y - cosA * wid)
            ..close();
          _outerPaint.color = color;
          canvas.drawPath(_polyPath, _outerPaint);
          canvas.drawCircle(Offset(b.x, b.y), r * 0.45, _corePaint);

        case BulletShape.shard:
          final ang = b.angle;
          final cosA = math.cos(ang);
          final sinA = math.sin(ang);
          final tip = r * 1.75;
          final wing = r * 1.05;
          _polyPath
            ..reset()
            ..moveTo(b.x + cosA * tip, b.y + sinA * tip)
            ..lineTo(b.x - cosA * r - sinA * wing, b.y - sinA * r + cosA * wing)
            ..lineTo(b.x - cosA * r + sinA * wing, b.y - sinA * r - cosA * wing)
            ..close();
          _outerPaint.color = color;
          canvas.drawPath(_polyPath, _outerPaint);
          canvas.drawCircle(Offset(b.x, b.y), r * 0.48, _corePaint);

        case BulletShape.beamPulse:
          final ang = b.angle;
          canvas.save();
          canvas.translate(b.x, b.y);
          canvas.rotate(ang);
          _haloPaint.color = color.withValues(alpha: 0.32);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: r * 4.2, height: r * 2.2),
              Radius.circular(r),
            ),
            _haloPaint,
          );
          _outerPaint.color = color;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: r * 3.4, height: r * 1.45),
              Radius.circular(r * 0.7),
            ),
            _outerPaint,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: r * 2.6, height: r * 0.68),
              Radius.circular(r * 0.35),
            ),
            _corePaint,
          );
          canvas.restore();
      }
    }
  }
}
