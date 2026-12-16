import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/services.dart';

import '../../domain/engine/arena_constants.dart';
import '../../domain/engine/bullet_pool.dart';
import '../../domain/engine/collision_system.dart';
import '../../domain/models/difficulty.dart';
import '../../domain/models/stage_models.dart';

class _ActiveEnemy {
  _ActiveEnemy({
    required this.kind,
    required this.x,
    required this.y,
    required this.targetY,
    required this.maxHp,
    required this.colorArgb,
    required this.startX,
    required this.isMiniBoss,
    required this.stayDurationSec,
  }) : hp = maxHp;

  final EnemyKind kind;
  final double startX;
  final double targetY;
  final double maxHp;
  final int colorArgb;
  final bool isMiniBoss;
  final double stayDurationSec;

  double x;
  double y;
  double hp;
  double age = 0.0;
  double fireCooldown = 0.8;
  double spin = 0.0;
  double hitFlash = 0.0;
}

/// Gestor de oleadas de enemigos menores con sprites dedicados y mini-jefe intermedio (RF-09, MNT-14).
class EnemyManagerComponent extends Component {
  EnemyManagerComponent({
    required this.stage,
    required this.difficulty,
    required this.enemyBullets,
    required this.playerBullets,
    required this.onEnemyKilled,
    required this.onEnemyHit,
    this.onMiniBossSpawned,
    this.onSplashBurst,
  });

  final StageDef stage;
  final Difficulty difficulty;
  final BulletPool enemyBullets;
  final BulletPool playerBullets;
  final void Function(
    double x,
    double y,
    int colorArgb,
    int points, {
    required bool isMiniBoss,
  }) onEnemyKilled;
  final void Function() onEnemyHit;
  final void Function()? onMiniBossSpawned;
  final void Function(double x, double y, int colorArgb)? onSplashBurst;

  final Map<EnemyKind, ui.Image> _sprites = {};
  final List<_ActiveEnemy> _enemies = [];
  int _nextWaveIndex = 0;
  double _elapsed = 0.0;

  double playerX = ArenaConstants.playerStartX;
  double playerY = ArenaConstants.playerStartY;

  final ui.Paint _spritePaint = ui.Paint()
    ..filterQuality = ui.FilterQuality.medium;
  final ui.Paint _hitFlashPaint = ui.Paint()
    ..color = const ui.Color(0x88FFFFFF)
    ..style = ui.PaintingStyle.fill;
  final ui.Paint _fillPaint = ui.Paint()..style = ui.PaintingStyle.fill;
  final ui.Paint _wingPaint = ui.Paint()..style = ui.PaintingStyle.fill;
  final ui.Paint _auraPaint = ui.Paint()..style = ui.PaintingStyle.fill;
  final ui.Paint _strokePaint = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.6;
  final ui.Paint _miniBossAuraPaint = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.4;
  final ui.Paint _corePaint = ui.Paint()..style = ui.PaintingStyle.fill;
  final ui.Paint _hpBgPaint = ui.Paint()
    ..color = const ui.Color(0x44E6B86A)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 2.2;
  final ui.Paint _hpPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFE09E)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 2.2;
  final ui.Path _path = ui.Path();

  static String spriteAssetFor(EnemyKind kind) {
    return switch (kind) {
      EnemyKind.droneLinear => 'assets/images/sprites/enemy_drone_linear.png',
      EnemyKind.hunterV => 'assets/images/sprites/enemy_hunter_v.png',
      EnemyKind.fanTurret => 'assets/images/sprites/enemy_fan_turret.png',
      EnemyKind.ringEmitter => 'assets/images/sprites/enemy_ring_emitter.png',
      EnemyKind.spiralDrone => 'assets/images/sprites/enemy_spiral_drone.png',
      EnemyKind.bounceTurret => 'assets/images/sprites/enemy_bounce_turret.png',
      EnemyKind.sniperNeedle => 'assets/images/sprites/enemy_sniper_needle.png',
    };
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    for (final kind in EnemyKind.values) {
      final img = await _tryLoadSprite(spriteAssetFor(kind));
      if (img != null) {
        _sprites[kind] = img;
      }
    }
  }

  @override
  void onRemove() {
    for (final img in _sprites.values) {
      img.dispose();
    }
    _sprites.clear();
    super.onRemove();
  }

  static Future<ui.Image?> _tryLoadSprite(String assetPath) async {
    try {
      final data = await rootBundle.load(assetPath);
      final completer = Completer<ui.Image>();
      ui.decodeImageFromList(data.buffer.asUint8List(), completer.complete);
      return await completer.future;
    } catch (_) {
      return null;
    }
  }

  bool get wavesFinished =>
      _elapsed >= stage.waveDurationSec &&
      _nextWaveIndex >= stage.waves.length &&
      _enemies.isEmpty;

  double get progress =>
      (_elapsed / stage.waveDurationSec).clamp(0.0, 1.0).toDouble();

  /// Devuelve la posición del enemigo activo más cercano a [(px), (py)] para disparos guiados (MNT-15).
  ({double x, double y})? nearestEnemyTo(double px, double py) {
    if (_enemies.isEmpty) return null;
    _ActiveEnemy? best;
    double bestDistSq = double.infinity;
    for (final e in _enemies) {
      if (e.y < 10.0 || e.y > ArenaConstants.height - 20.0) continue;
      final dx = e.x - px;
      final dy = e.y - py;
      final dSq = dx * dx + dy * dy;
      if (dSq < bestDistSq) {
        bestDistSq = dSq;
        best = e;
      }
    }
    return best == null ? null : (x: best.x, y: best.y);
  }

  void _applySplashDamage(
    double sx,
    double sy,
    double radius,
    double damage,
    _ActiveEnemy directTarget,
  ) {
    final rSq = radius * radius;
    onSplashBurst?.call(sx, sy, 0xFFFF7849);
    for (final other in _enemies) {
      if (identical(other, directTarget)) continue;
      final dx = other.x - sx;
      final dy = other.y - sy;
      if (dx * dx + dy * dy <= rSq) {
        other.hp -= damage;
        other.hitFlash = 0.10;
      }
    }
  }

  void reset() {
    _enemies.clear();
    _nextWaveIndex = 0;
    _elapsed = 0.0;
  }

  /// Daño de área de la bomba a todos los enemigos menores activos (RF-14).
  void applyBombDamage(double damage) {
    for (int i = _enemies.length - 1; i >= 0; i--) {
      final e = _enemies[i];
      e.hp -= damage;
      e.hitFlash = 0.12;
      if (e.hp <= 0) {
        onEnemyKilled(
          e.x,
          e.y,
          e.colorArgb,
          e.isMiniBoss ? 3500 : 800,
          isMiniBoss: e.isMiniBoss,
        );
        _enemies.removeAt(i);
      }
    }
  }

  void clearAll() {
    _enemies.clear();
  }

  @override
  void update(double dt) {
    _elapsed += dt;

    while (_nextWaveIndex < stage.waves.length &&
        _elapsed >= stage.waves[_nextWaveIndex].triggerTimeSec) {
      _spawnWave(stage.waves[_nextWaveIndex]);
      _nextWaveIndex++;
    }

    for (int i = _enemies.length - 1; i >= 0; i--) {
      final e = _enemies[i];
      e.age += dt;
      if (e.hitFlash > 0) e.hitFlash = math.max(0.0, e.hitFlash - dt);

      // Movimiento según tipo
      if (e.y < e.targetY && e.age < 1.4) {
        e.y += (e.targetY - e.y) * math.min(1.0, dt * 4.0);
      } else if (e.age > e.stayDurationSec) {
        // Retirada suave tras cumplir su estancia
        e.y -= 130.0 * dt;
      } else if (e.isMiniBoss) {
        e.x = (e.startX + math.sin(e.age * 1.15) * 68.0)
            .clamp(36.0, ArenaConstants.width - 36.0);
      } else {
        switch (e.kind) {
          case EnemyKind.droneLinear:
            e.x = (e.startX + math.sin(e.age * 1.8) * 32.0)
                .clamp(22.0, ArenaConstants.width - 22.0);
          case EnemyKind.hunterV:
            e.x = (e.startX + math.sin(e.age * 2.4) * 44.0)
                .clamp(22.0, ArenaConstants.width - 22.0);
            e.y += 18.0 * dt;
          case EnemyKind.fanTurret:
          case EnemyKind.ringEmitter:
          case EnemyKind.bounceTurret:
            e.x = (e.startX + math.sin(e.age * 1.1) * 18.0)
                .clamp(24.0, ArenaConstants.width - 24.0);
          case EnemyKind.spiralDrone:
            e.x = (e.startX + math.cos(e.age * 1.7) * 42.0)
                .clamp(24.0, ArenaConstants.width - 24.0);
          case EnemyKind.sniperNeedle:
            e.x = (e.startX + math.sin(e.age * 1.5) * 28.0)
                .clamp(24.0, ArenaConstants.width - 24.0);
        }
      }

      // Disparo enemigo escalado por dificultad
      if (e.age >= 0.7 && e.age <= e.stayDurationSec - 0.3) {
        e.fireCooldown -= dt * difficulty.fireRateScale;
        if (e.fireCooldown <= 0) {
          _fireEnemy(e);
        }
      }

      // Colisión contra disparos del jugador
      final dmg = CollisionSystem.evaluatePlayerShotsAgainstTarget(
        targetX: e.x,
        targetY: e.y,
        targetRadius: e.isMiniBoss ? 20.0 : ArenaConstants.enemyRadius,
        playerBullets: playerBullets,
        onSplashImpact: (sx, sy, splashRadius, splashDmg) {
          _applySplashDamage(sx, sy, splashRadius, splashDmg, e);
        },
      );
      if (dmg > 0) {
        e.hp -= dmg;
        e.hitFlash = 0.08;
        onEnemyHit();
      }
    }

    // Limpiar enemigos derrotados (incluye bajas por daño explosivo splash) o fuera de pantalla
    for (int i = _enemies.length - 1; i >= 0; i--) {
      final e = _enemies[i];
      if (e.hp <= 0) {
        _spawnRevengeBulletsIfNeeded(e);
        onEnemyKilled(
          e.x,
          e.y,
          e.colorArgb,
          e.isMiniBoss ? 3500 : 1000,
          isMiniBoss: e.isMiniBoss,
        );
        _enemies.removeAt(i);
        continue;
      }

      if (e.y < -45 || e.y > ArenaConstants.height + 40) {
        _enemies.removeAt(i);
      }
    }
  }

  void _spawnWave(WaveSpawnEvent wave) {
    if (wave.isMiniBoss) {
      onMiniBossSpawned?.call();
    }
    for (int i = 0; i < wave.count; i++) {
      final sx = (wave.startX + i * wave.spacingX)
          .clamp(26.0, ArenaConstants.width - 26.0);
      final vOffset = wave.kind == EnemyKind.hunterV
          ? (i - (wave.count - 1) / 2).abs() * 18.0
          : 0.0;
      _enemies.add(
        _ActiveEnemy(
          kind: wave.kind,
          x: sx,
          y: -24.0 - i * 16.0,
          targetY: wave.targetY + vOffset,
          maxHp: wave.baseHp * difficulty.hpScale,
          colorArgb: wave.colorArgb,
          startX: sx,
          isMiniBoss: wave.isMiniBoss,
          stayDurationSec: wave.stayDurationSec,
        ),
      );
    }
  }

  /// Regla C (MNT-11): al morir enemigos menores en Lunático sueltan 3 orbes lentos dirigidos.
  void _spawnRevengeBulletsIfNeeded(_ActiveEnemy e) {
    final count = difficulty.revengeBulletsCount;
    if (count <= 0) return;
    final dx = playerX - e.x;
    final dy = playerY - e.y;
    if (dx * dx + dy * dy <= 42.0 * 42.0) return;

    final aim = math.atan2(dy, dx);
    const spread = 0.52;
    final start = count == 1 ? aim : aim - spread * 0.5;
    final step = count == 1 ? 0.0 : spread / (count - 1);
    const revengeSpeed = 108.0;

    for (int k = 0; k < count; k++) {
      final a = start + step * k;
      enemyBullets.spawn(
        x: e.x,
        y: e.y,
        vx: math.cos(a) * revengeSpeed,
        vy: math.sin(a) * revengeSpeed,
        radius: 3.8,
        shape: BulletShape.orb,
        colorArgb: 0xFFC084FC,
      );
    }
  }

  void _fireEnemy(_ActiveEnemy e) {
    final aim = math.atan2(playerY - e.y, playerX - e.x);
    final spd = 140.0 * difficulty.speedScale;

    switch (e.kind) {
      case EnemyKind.droneLinear:
        e.fireCooldown = 1.25;
        enemyBullets.spawn(
          x: e.x,
          y: e.y + 8,
          vx: math.cos(aim) * spd,
          vy: math.sin(aim) * spd,
          radius: 4.0,
          shape: BulletShape.orb,
          colorArgb: e.colorArgb,
        );

      case EnemyKind.hunterV:
        e.fireCooldown = 1.35;
        for (final off in [-0.22, 0.0, 0.22]) {
          final a = aim + off;
          enemyBullets.spawn(
            x: e.x,
            y: e.y + 8,
            vx: math.cos(a) * spd * 1.05,
            vy: math.sin(a) * spd * 1.05,
            radius: 3.8,
            shape: BulletShape.shard,
            colorArgb: e.colorArgb,
          );
        }

      case EnemyKind.fanTurret:
        e.fireCooldown = 1.45;
        final n = (5 * difficulty.densityScale).round().clamp(3, 9);
        final start = aim - 0.55;
        final step = 1.10 / (n - 1);
        for (int i = 0; i < n; i++) {
          final a = start + step * i;
          enemyBullets.spawn(
            x: e.x,
            y: e.y + 6,
            vx: math.cos(a) * spd,
            vy: math.sin(a) * spd,
            radius: 4.0,
            shape: BulletShape.diamond,
            colorArgb: e.colorArgb,
          );
        }

      case EnemyKind.ringEmitter:
        e.fireCooldown = 1.75;
        final n = (10 * difficulty.densityScale).round().clamp(6, 18);
        final step = (math.pi * 2) / n;
        for (int i = 0; i < n; i++) {
          final a = e.spin + step * i;
          enemyBullets.spawn(
            x: e.x,
            y: e.y,
            vx: math.cos(a) * spd * 0.85,
            vy: math.sin(a) * spd * 0.85,
            radius: 4.0,
            shape: BulletShape.orb,
            colorArgb: e.colorArgb,
          );
        }
        e.spin += 0.3;

      case EnemyKind.spiralDrone:
        e.fireCooldown = 0.42;
        for (int arm = 0; arm < 2; arm++) {
          final a = e.spin + arm * math.pi;
          enemyBullets.spawn(
            x: e.x,
            y: e.y,
            vx: math.cos(a) * spd * 0.9,
            vy: math.sin(a) * spd * 0.9,
            radius: 3.8,
            shape: BulletShape.diamond,
            colorArgb: e.colorArgb,
          );
        }
        e.spin += 0.48;

      case EnemyKind.bounceTurret:
        e.fireCooldown = 1.55;
        for (final a in [0.55, 1.15, math.pi - 1.15, math.pi - 0.55]) {
          enemyBullets.spawn(
            x: e.x,
            y: e.y + 4,
            vx: math.cos(a) * spd * 1.05,
            vy: math.sin(a) * spd * 1.05,
            radius: 4.0,
            shape: BulletShape.shard,
            colorArgb: e.colorArgb,
            bouncesLeft: 1,
          );
        }

      case EnemyKind.sniperNeedle:
        e.fireCooldown = 1.15;
        for (final spdFactor in [1.15, 1.38]) {
          enemyBullets.spawn(
            x: e.x,
            y: e.y + 6,
            vx: math.cos(aim) * spd * spdFactor,
            vy: math.sin(aim) * spd * spdFactor,
            radius: 3.8,
            shape: BulletShape.needle,
            colorArgb: e.colorArgb,
          );
        }
    }

    if (e.isMiniBoss) {
      e.fireCooldown = math.min(e.fireCooldown, 0.92);
      for (final off in const [-0.30, 0.0, 0.30]) {
        final a = aim + off;
        enemyBullets.spawn(
          x: e.x,
          y: e.y + 10,
          vx: math.cos(a) * spd * 1.12,
          vy: math.sin(a) * spd * 1.12,
          radius: 4.0,
          shape: BulletShape.needle,
          colorArgb: 0xFFE6B86A,
        );
      }
    }
  }

  @override
  void render(ui.Canvas canvas) {
    for (final e in _enemies) {
      final color =
          e.hitFlash > 0 ? const ui.Color(0xFFFFFFFF) : ui.Color(e.colorArgb);
      final radius = e.isMiniBoss ? 22.0 : ArenaConstants.enemyRadius;

      // Mahoujin compacto detrás del mini-jefe intermedio
      if (e.isMiniBoss) {
        const ringR = 30.0;
        _miniBossAuraPaint.color = const ui.Color(0xAAE6B86A);
        canvas.drawCircle(ui.Offset(e.x, e.y), ringR, _miniBossAuraPaint);
        _path.reset();
        for (int s = 0; s < 6; s++) {
          final ang = e.age * 1.4 + (math.pi * 2 * s) / 6;
          final px = e.x + math.cos(ang) * ringR;
          final py = e.y + math.sin(ang) * ringR;
          if (s == 0) {
            _path.moveTo(px, py);
          } else {
            _path.lineTo(px, py);
          }
        }
        _path.close();
        _miniBossAuraPaint.color = color.withValues(alpha: 0.72);
        canvas.drawPath(_path, _miniBossAuraPaint);
      }

      // Halo espiritual suave
      _auraPaint.color = color.withValues(alpha: e.isMiniBoss ? 0.30 : 0.22);
      canvas.drawCircle(ui.Offset(e.x, e.y), radius + 3.5, _auraPaint);

      final sprite = _sprites[e.kind];
      if (sprite != null) {
        final drawSize = e.isMiniBoss ? 56.0 : 34.0;
        final bobY = math.sin(e.age * 4.0) * 1.6;
        final angle = e.kind == EnemyKind.spiralDrone
            ? e.age * 2.8
            : math.sin(e.age * 3.5) * 0.06;

        canvas.save();
        canvas.translate(e.x, e.y + bobY);
        canvas.rotate(angle);
        final dst = ui.Rect.fromCenter(
          center: ui.Offset.zero,
          width: drawSize,
          height: drawSize,
        );
        canvas.drawImageRect(
          sprite,
          ui.Rect.fromLTWH(
            0,
            0,
            sprite.width.toDouble(),
            sprite.height.toDouble(),
          ),
          dst,
          _spritePaint,
        );
        canvas.restore();

        if (e.hitFlash > 0) {
          canvas.drawCircle(ui.Offset(e.x, e.y), radius * 0.75, _hitFlashPaint);
        }
      } else {
        // Respaldo vectorial en pruebas sin bundle de imágenes
        final flutter = math.sin(e.age * 14.0) * 3.2;
        _wingPaint.color = const ui.Color(0x88FDF3E0);
        _path
          ..reset()
          ..moveTo(e.x - 3, e.y - 2)
          ..lineTo(e.x - radius - 3, e.y - 6 - flutter)
          ..lineTo(e.x - radius, e.y + 4 + flutter * 0.4)
          ..close();
        canvas.drawPath(_path, _wingPaint);
        _path
          ..reset()
          ..moveTo(e.x + 3, e.y - 2)
          ..lineTo(e.x + radius + 3, e.y - 6 - flutter)
          ..lineTo(e.x + radius, e.y + 4 + flutter * 0.4)
          ..close();
        canvas.drawPath(_path, _wingPaint);

        _fillPaint.color = const ui.Color(0xFF1B0A18);
        _strokePaint.color = color;
        canvas.drawCircle(ui.Offset(e.x, e.y), radius * 0.72, _fillPaint);
        canvas.drawCircle(ui.Offset(e.x, e.y), radius * 0.72, _strokePaint);

        _corePaint.color = color.withValues(alpha: 0.80);
        canvas.drawCircle(ui.Offset(e.x, e.y), 4.6, _corePaint);
        _corePaint.color = const ui.Color(0xFFFFFFFF);
        canvas.drawCircle(ui.Offset(e.x, e.y), 2.2, _corePaint);
      }

      // Arco de vida si ha recibido daño o es mini-jefe
      if (e.hp < e.maxHp || e.isMiniBoss) {
        final ratio = (e.hp / e.maxHp).clamp(0.0, 1.0);
        final rect =
            ui.Rect.fromCircle(center: ui.Offset(e.x, e.y), radius: radius + 4.5);
        canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, _hpBgPaint);
        _hpPaint.color = color;
        canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * ratio, false, _hpPaint);
      }
    }
  }
}
