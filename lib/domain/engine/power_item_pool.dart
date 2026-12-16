import 'dart:math' as math;

import 'arena_constants.dart';

/// Ranura pre-asignada para ítem coleccionable de Poder (MNT-07).
class PowerItemSlot {
  bool active = false;
  double x = 0.0;
  double y = 0.0;
  double vx = 0.0;
  double vy = 0.0;
  double powerValue = ArenaConstants.powerDropSmall;
  bool isLarge = false;
  bool magnetized = false;
}

/// Resultado de actualizar y recolectar ítems de Poder en un paso.
class PowerCollectResult {
  const PowerCollectResult({
    required this.collectedCount,
    required this.gainedPower,
    required this.bonusScore,
  });

  final int collectedCount;
  final double gainedPower;
  final int bonusScore;
}

/// Pool fijo de ítems de Poder (`1.00`..`4.00`) sin asignaciones por cuadro (RNF-02, MNT-07).
class PowerItemPool {
  PowerItemPool({int capacity = ArenaConstants.powerItemPoolCapacity})
      : slots = List<PowerItemSlot>.generate(
          capacity,
          (_) => PowerItemSlot(),
          growable: false,
        );

  final List<PowerItemSlot> slots;
  int _activeCount = 0;

  int get capacity => slots.length;
  int get activeCount => _activeCount;

  bool spawn({
    required double x,
    required double y,
    double vx = 0.0,
    double vy = -75.0,
    bool isLarge = false,
  }) {
    for (int i = 0; i < slots.length; i++) {
      final s = slots[i];
      if (!s.active) {
        s.active = true;
        s.x = x.clamp(12.0, ArenaConstants.width - 12.0);
        s.y = y.clamp(16.0, ArenaConstants.height - 20.0);
        s.vx = vx;
        s.vy = vy;
        s.isLarge = isLarge;
        s.powerValue = isLarge
            ? ArenaConstants.powerDropLarge
            : ArenaConstants.powerDropSmall;
        s.magnetized = false;
        _activeCount++;
        return true;
      }
    }
    return false;
  }

  PowerCollectResult updateAndCollect({
    required double dt,
    required double playerX,
    required double playerY,
    required bool isFocused,
    required double currentPower,
  }) {
    if (_activeCount == 0) {
      return const PowerCollectResult(
        collectedCount: 0,
        gainedPower: 0.0,
        bonusScore: 0,
      );
    }

    int collected = 0;
    double powerDelta = 0.0;
    int bonusPts = 0;
    final magnetRadius = isFocused
        ? ArenaConstants.powerFocusMagnetRadius
        : ArenaConstants.powerMagnetRadius;
    final magnetSq = magnetRadius * magnetRadius;
    const pickupSq =
        ArenaConstants.powerPickupRadius * ArenaConstants.powerPickupRadius;
    final autoCollectAll = playerY <= ArenaConstants.powerAutoCollectY;

    for (int i = 0; i < slots.length; i++) {
      final s = slots[i];
      if (!s.active) continue;

      final dx = playerX - s.x;
      final dy = playerY - s.y;
      final distSq = dx * dx + dy * dy;

      if (autoCollectAll || distSq <= magnetSq) {
        s.magnetized = true;
      }

      if (s.magnetized) {
        final dist = math.sqrt(distSq);
        if (dist > 0.001) {
          const pullSpeed = 340.0;
          s.vx = (dx / dist) * pullSpeed;
          s.vy = (dy / dist) * pullSpeed;
        }
        s.x += s.vx * dt;
        s.y += s.vy * dt;
      } else {
        // Impulso inicial hacia arriba y caída suave estilo danmaku
        s.vy = math.min(92.0, s.vy + 150.0 * dt);
        s.vx *= 0.94;
        s.x = (s.x + s.vx * dt).clamp(10.0, ArenaConstants.width - 10.0);
        s.y += s.vy * dt;
      }

      final ndx = playerX - s.x;
      final ndy = playerY - s.y;
      if (ndx * ndx + ndy * ndy <= pickupSq) {
        s.active = false;
        _activeCount--;
        collected++;
        if (currentPower + powerDelta >= ArenaConstants.maxPower - 0.0001) {
          bonusPts += s.isLarge ? 1500 : 500;
        } else {
          powerDelta += s.powerValue;
        }
        continue;
      }

      if (s.y > ArenaConstants.height + 24.0) {
        s.active = false;
        _activeCount--;
      }
    }

    return PowerCollectResult(
      collectedCount: collected,
      gainedPower: powerDelta,
      bonusScore: bonusPts,
    );
  }

  void clearAll() {
    for (int i = 0; i < slots.length; i++) {
      slots[i].active = false;
    }
    _activeCount = 0;
  }
}
