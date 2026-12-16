import 'dart:math' as math;

import '../models/stage_models.dart';
import 'arena_constants.dart';

/// Ranura mutable pre-asignada para reutilización de proyectiles (RNF-02, D-02).
class BulletSlot {
  bool active = false;
  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;
  double accel = 0;
  double angularVel = 0;
  double radius = 4.0;
  BulletShape shape = BulletShape.orb;
  int colorArgb = 0xFFFFFFFF;
  double damage = 1.0;
  int bouncesLeft = 0;
  double splitTimer = 0.0;
  int splitCount = 0;
  bool grazed = false;
  double age = 0.0;
  bool homing = false;
  int pierceLeft = 0;
  double hitCooldown = 0.0;
  double splashRadius = 0.0;

  double get angle => math.atan2(vy, vx);
}

/// Pool pre-asignado de proyectiles de tamaño fijo (D-02 ajustado por dificultad).
class BulletPool {
  BulletPool({required this.capacity})
      : assert(capacity > 0),
        slots = List<BulletSlot>.generate(
          capacity,
          (_) => BulletSlot(),
          growable: false,
        );

  final int capacity;
  final List<BulletSlot> slots;

  int _cursor = 0;
  int _activeCount = 0;

  int get activeCount => _activeCount;

  /// Intenta activar una ranura libre sin crear objetos nuevos.
  bool spawn({
    required double x,
    required double y,
    required double vx,
    required double vy,
    required double radius,
    required BulletShape shape,
    required int colorArgb,
    double damage = 1.0,
    double accel = 0.0,
    double angularVel = 0.0,
    int bouncesLeft = 0,
    double splitTimer = 0.0,
    int splitCount = 0,
    bool homing = false,
    int pierceLeft = 0,
    double splashRadius = 0.0,
  }) {
    if (_activeCount >= capacity) return false;
    for (int i = 0; i < capacity; i++) {
      final idx = (_cursor + i) % capacity;
      final slot = slots[idx];
      if (!slot.active) {
        slot.active = true;
        slot.x = x;
        slot.y = y;
        slot.vx = vx;
        slot.vy = vy;
        slot.accel = accel;
        slot.angularVel = angularVel;
        slot.radius = radius;
        slot.shape = shape;
        slot.colorArgb = colorArgb;
        slot.damage = damage;
        slot.bouncesLeft = bouncesLeft;
        slot.splitTimer = splitTimer;
        slot.splitCount = splitCount;
        slot.grazed = false;
        slot.age = 0.0;
        slot.homing = homing;
        slot.pierceLeft = pierceLeft;
        slot.hitCooldown = 0.0;
        slot.splashRadius = splashRadius;
        _cursor = (idx + 1) % capacity;
        _activeCount++;
        return true;
      }
    }
    return false;
  }

  void deactivate(BulletSlot slot) {
    if (!slot.active) return;
    slot.active = false;
    _activeCount--;
  }

  /// Actualiza física, rebotes laterales, división secundaria y limpieza fuera de bordes.
  void update(double dt) {
    if (_activeCount == 0 || dt <= 0) return;

    const minX = -ArenaConstants.bulletDespawnMargin;
    const maxX = ArenaConstants.width + ArenaConstants.bulletDespawnMargin;
    const minY = -ArenaConstants.bulletDespawnMargin;
    const maxY = ArenaConstants.height + ArenaConstants.bulletDespawnMargin;

    for (int i = 0; i < capacity; i++) {
      final b = slots[i];
      if (!b.active) continue;

      b.age += dt;
      if (b.hitCooldown > 0.0) {
        b.hitCooldown = math.max(0.0, b.hitCooldown - dt);
      }

      if (b.angularVel != 0.0) {
        final dTheta = b.angularVel * dt;
        final cosT = math.cos(dTheta);
        final sinT = math.sin(dTheta);
        final nvx = b.vx * cosT - b.vy * sinT;
        final nvy = b.vx * sinT + b.vy * cosT;
        b.vx = nvx;
        b.vy = nvy;
        // Decaimiento progresivo para evitar órbitas cerradas sin alcance inferior (MNT-08)
        b.angularVel *= math.exp(-0.95 * dt);
        if (b.angularVel.abs() < 0.01) {
          b.angularVel = 0.0;
        }
      }

      if (b.accel != 0.0) {
        final speedSq = b.vx * b.vx + b.vy * b.vy;
        if (speedSq > 0.0001) {
          final speed = math.sqrt(speedSq);
          final nextSpeed = (speed + b.accel * dt).clamp(25.0, 460.0);
          final factor = nextSpeed / speed;
          b.vx *= factor;
          b.vy *= factor;
        }
      }

      b.x += b.vx * dt;
      b.y += b.vy * dt;

      if (b.bouncesLeft > 0) {
        if (b.x <= 4.0 && b.vx < 0) {
          b.x = 4.0;
          b.vx = -b.vx;
          b.bouncesLeft--;
        } else if (b.x >= ArenaConstants.width - 4.0 && b.vx > 0) {
          b.x = ArenaConstants.width - 4.0;
          b.vx = -b.vx;
          b.bouncesLeft--;
        }
      }

      if (b.splitCount > 0 && b.splitTimer > 0) {
        b.splitTimer -= dt;
        if (b.splitTimer <= 0) {
          final sx = b.x;
          final sy = b.y;
          final scount = b.splitCount;
          final scolor = b.colorArgb;
          final baseAngle = math.atan2(b.vy, b.vx);
          final baseSpeed = math.sqrt(b.vx * b.vx + b.vy * b.vy).clamp(80.0, 220.0);
          deactivate(b);
          final step = (math.pi * 2) / scount;
          for (int k = 0; k < scount; k++) {
            final ang = baseAngle + step * k;
            spawn(
              x: sx,
              y: sy,
              vx: math.cos(ang) * baseSpeed * 0.85,
              vy: math.sin(ang) * baseSpeed * 0.85,
              radius: 3.4,
              shape: BulletShape.shard,
              colorArgb: scolor,
            );
          }
          continue;
        }
      }

      if (b.x < minX || b.x > maxX || b.y < minY || b.y > maxY) {
        deactivate(b);
      }
    }
  }

  /// Limpia todos los proyectiles activos y devuelve cuántos fueron eliminados.
  int clearAll() {
    int removed = 0;
    for (int i = 0; i < capacity; i++) {
      final b = slots[i];
      if (b.active) {
        b.active = false;
        removed++;
      }
    }
    _activeCount = 0;
    return removed;
  }

  /// Limpia proyectiles dentro de un radio (usado al recibir daño, RF-13).
  int clearWithinRadius(double cx, double cy, double radius) {
    if (_activeCount == 0) return 0;
    final rSq = radius * radius;
    int removed = 0;
    for (int i = 0; i < capacity; i++) {
      final b = slots[i];
      if (!b.active) continue;
      final dx = b.x - cx;
      final dy = b.y - cy;
      if (dx * dx + dy * dy <= rSq) {
        deactivate(b);
        removed++;
      }
    }
    return removed;
  }

  /// Orienta suavemente proyectiles teledirigidos hacia [(targetX), (targetY)] (MNT-15).
  void steerHomingBullets({
    required double targetX,
    required double targetY,
    required double dt,
    double turnRate = 5.5,
  }) {
    if (_activeCount == 0 || dt <= 0) return;
    final maxTurn = turnRate * dt;
    for (int i = 0; i < capacity; i++) {
      final b = slots[i];
      if (!b.active || !b.homing) continue;
      final desired = math.atan2(targetY - b.y, targetX - b.x);
      final current = math.atan2(b.vy, b.vx);
      double diff = desired - current;
      while (diff > math.pi) {
        diff -= math.pi * 2;
      }
      while (diff < -math.pi) {
        diff += math.pi * 2;
      }
      final step = diff.clamp(-maxTurn, maxTurn).toDouble();
      final nextAngle = current + step;
      final speed = math.sqrt(b.vx * b.vx + b.vy * b.vy);
      b.vx = math.cos(nextAngle) * speed;
      b.vy = math.sin(nextAngle) * speed;
    }
  }
}
