import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/engine/arena_constants.dart';

class _ParticleSlot {
  bool active = false;
  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;
  double life = 0;
  double maxLife = 0.4;
  double size = 2.0;
  int colorArgb = 0xFFFFFFFF;
}

class _Shockwave {
  bool active = false;
  double x = 0;
  double y = 0;
  double radius = 0;
  double maxRadius = 260;
  double speed = 520;
  int colorArgb = 0xFF00F0FF;
}

/// Pool pre-asignado de partículas neón y ondas expansivas (RNF-02, D-02).
class ParticlePoolComponent extends Component {
  ParticlePoolComponent()
      : _slots = List<_ParticleSlot>.generate(
          ArenaConstants.particlePoolCapacity,
          (_) => _ParticleSlot(),
          growable: false,
        ),
        _waves = List<_Shockwave>.generate(4, (_) => _Shockwave(), growable: false);

  final List<_ParticleSlot> _slots;
  final List<_Shockwave> _waves;
  final math.Random _rng = math.Random();
  final Paint _particlePaint = Paint()..style = PaintingStyle.fill;
  final Paint _wavePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  int _cursor = 0;

  void burst(double x, double y, int colorArgb, {int count = 12, double speed = 130}) {
    for (int i = 0; i < count; i++) {
      final slot = _nextSlot();
      final ang = _rng.nextDouble() * math.pi * 2;
      final spd = speed * (0.35 + _rng.nextDouble() * 0.85);
      slot.active = true;
      slot.x = x;
      slot.y = y;
      slot.vx = math.cos(ang) * spd;
      slot.vy = math.sin(ang) * spd;
      slot.maxLife = 0.25 + _rng.nextDouble() * 0.35;
      slot.life = slot.maxLife;
      slot.size = 1.6 + _rng.nextDouble() * 2.2;
      slot.colorArgb = colorArgb;
    }
  }

  void grazeSpark(double x, double y) {
    burst(x, y, 0xFFFFD584, count: 4, speed: 95);
  }

  void spawnShockwave(
    double x,
    double y,
    int colorArgb, {
    double maxRadius = 380,
    double speed = 520,
  }) {
    for (final w in _waves) {
      if (!w.active) {
        w.active = true;
        w.x = x;
        w.y = y;
        w.radius = 12;
        w.maxRadius = maxRadius;
        w.speed = speed;
        w.colorArgb = colorArgb;
        return;
      }
    }
  }

  _ParticleSlot _nextSlot() {
    final slot = _slots[_cursor];
    _cursor = (_cursor + 1) % _slots.length;
    return slot;
  }

  void clear() {
    for (final s in _slots) {
      s.active = false;
    }
    for (final w in _waves) {
      w.active = false;
    }
  }

  @override
  void update(double dt) {
    for (final s in _slots) {
      if (!s.active) continue;
      s.life -= dt;
      if (s.life <= 0) {
        s.active = false;
        continue;
      }
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.vx *= 0.94;
      s.vy *= 0.94;
    }

    for (final w in _waves) {
      if (!w.active) continue;
      w.radius += w.speed * dt;
      if (w.radius >= w.maxRadius) {
        w.active = false;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    for (final w in _waves) {
      if (!w.active) continue;
      final t = (1.0 - w.radius / w.maxRadius).clamp(0.0, 1.0);
      _wavePaint
        ..color = Color(w.colorArgb).withValues(alpha: t * 0.78)
        ..strokeWidth = 2.0 + t * 5.0;
      canvas.drawCircle(Offset(w.x, w.y), w.radius, _wavePaint);
    }

    for (final s in _slots) {
      if (!s.active) continue;
      final alpha = (s.life / s.maxLife).clamp(0.0, 1.0);
      _particlePaint.color = Color(s.colorArgb).withValues(alpha: alpha);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(s.x, s.y),
          width: s.size * 1.8,
          height: s.size * 1.8,
        ),
        _particlePaint,
      );
    }
  }
}
