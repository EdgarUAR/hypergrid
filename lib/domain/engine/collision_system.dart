import 'arena_constants.dart';
import 'bullet_pool.dart';

/// Resultado de evaluar al jugador contra el pool de proyectiles enemigos.
class PlayerCollisionResult {
  const PlayerCollisionResult({
    required this.hit,
    required this.newGrazes,
  });

  final bool hit;
  final int newGrazes;
}

/// Posición lógica 2D simple en la arena.
class ArenaPoint {
  const ArenaPoint(this.x, this.y);

  final double x;
  final double y;
}

/// Sistema de colisiones matemáticas círculo-círculo (RF-12, RF-15, RN-01..RN-04).
class CollisionSystem {
  const CollisionSystem._();

  /// Recorta la posición del jugador a los límites jugables (RN-01).
  static ArenaPoint clampPlayerPosition(double x, double y) {
    return ArenaPoint(
      x.clamp(ArenaConstants.playerMinX, ArenaConstants.playerMaxX).toDouble(),
      y.clamp(ArenaConstants.playerMinY, ArenaConstants.playerMaxY).toDouble(),
    );
  }

  /// Aplica arrastre relativo con factor focus y sensibilidad (RF-05, RN-05).
  static ArenaPoint applyRelativeDrag({
    required double currentX,
    required double currentY,
    required double deltaX,
    required double deltaY,
    required double sensitivity,
    required bool isFocused,
  }) {
    final scale = sensitivity * (isFocused ? ArenaConstants.focusSpeedFactor : 1.0);
    return clampPlayerPosition(
      currentX + deltaX * scale,
      currentY + deltaY * scale,
    );
  }

  /// Evalúa colisión de hitbox y detección de graze único por proyectil (RN-02, RN-03, RN-04).
  static PlayerCollisionResult evaluatePlayerBullets({
    required double playerX,
    required double playerY,
    required bool invulnerable,
    required BulletPool enemyBullets,
  }) {
    if (enemyBullets.activeCount == 0) {
      return const PlayerCollisionResult(hit: false, newGrazes: 0);
    }

    int newGrazes = 0;
    const hitR = ArenaConstants.playerHitboxRadius;
    const grazeR = ArenaConstants.playerGrazeRadius;

    for (int i = 0; i < enemyBullets.capacity; i++) {
      final b = enemyBullets.slots[i];
      if (!b.active) continue;

      final dx = b.x - playerX;
      final dy = b.y - playerY;
      final distSq = dx * dx + dy * dy;

      // Prioridad de impacto sobre hitbox si no es invulnerable (RN-04).
      final hitSum = hitR + b.radius * 0.72;
      if (!invulnerable && distSq <= hitSum * hitSum) {
        enemyBullets.deactivate(b);
        return PlayerCollisionResult(hit: true, newGrazes: newGrazes);
      }

      // Graze único por proyectil (RN-03).
      if (!b.grazed) {
        final grazeSum = grazeR + b.radius;
        if (distSq <= grazeSum * grazeSum) {
          b.grazed = true;
          newGrazes++;
        }
      }
    }

    return PlayerCollisionResult(hit: false, newGrazes: newGrazes);
  }

  /// Comprueba impactos de disparos del jugador contra un objetivo circular.
  /// Devuelve el daño total infligido en este paso.
  static double evaluatePlayerShotsAgainstTarget({
    required double targetX,
    required double targetY,
    required double targetRadius,
    required BulletPool playerBullets,
    void Function(double sx, double sy, double splashRadius, double splashDmg)?
        onSplashImpact,
  }) {
    if (playerBullets.activeCount == 0) return 0.0;
    double totalDamage = 0.0;

    for (int i = 0; i < playerBullets.capacity; i++) {
      final b = playerBullets.slots[i];
      if (!b.active || b.hitCooldown > 0.0) continue;
      final dx = b.x - targetX;
      final dy = b.y - targetY;
      final rSum = targetRadius + b.radius;
      if (dx * dx + dy * dy <= rSum * rSum) {
        totalDamage += b.damage;
        if (b.splashRadius > 0.0 && onSplashImpact != null) {
          onSplashImpact(b.x, b.y, b.splashRadius, b.damage * 0.55);
        }
        if (b.pierceLeft > 0) {
          b.pierceLeft--;
          b.hitCooldown = 0.18;
        } else {
          playerBullets.deactivate(b);
        }
      }
    }

    return totalDamage;
  }
}
