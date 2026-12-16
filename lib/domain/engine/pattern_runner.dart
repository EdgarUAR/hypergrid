import 'dart:math' as math;

import '../models/difficulty.dart';
import '../models/stage_models.dart';
import 'arena_constants.dart';
import 'bullet_pool.dart';

/// Estado de ejecución de un emisor individual durante una fase.
class EmitterRuntimeState {
  EmitterRuntimeState(this.spec) : cooldown = spec.startDelaySec;

  final EmitterSpec spec;
  double cooldown;
  double elapsed = 0.0;
  double spinAngle = 0.0;
  double spinDirection = 1.0;
  double reverseTimer = 0.0;
  int volleyIndex = 0;
}

/// Motor declarativo que ejecuta los patrones de cualquier fase de jefe (D-03, RN-08).
class PatternRunner {
  PatternRunner({
    required this.difficulty,
    required List<EmitterSpec> emitters,
  }) : states = emitters.map(EmitterRuntimeState.new).toList(growable: false);

  final Difficulty difficulty;
  final List<EmitterRuntimeState> states;

  /// Actualiza todos los emisores de la fase actual y dispara balas en [pool].
  /// Devuelve cuántos proyectiles fueron emitidos en este paso.
  int update({
    required double dt,
    required double originX,
    required double originY,
    required double playerX,
    required double playerY,
    required BulletPool pool,
    double intensityMultiplier = 1.0,
  }) {
    int spawnedTotal = 0;

    for (final state in states) {
      final spec = state.spec;
      state.elapsed += dt;

      if (spec.reverseEverySec > 0) {
        state.reverseTimer += dt;
        if (state.reverseTimer >= spec.reverseEverySec) {
          state.reverseTimer -= spec.reverseEverySec;
          state.spinDirection = -state.spinDirection;
        }
      }

      state.cooldown -= dt * difficulty.fireRateScale * intensityMultiplier;
      while (state.cooldown <= 0) {
        state.cooldown += spec.intervalSec;
        spawnedTotal += _fireVolley(
          state: state,
          originX: originX,
          originY: originY,
          playerX: playerX,
          playerY: playerY,
          pool: pool,
          intensityMultiplier: intensityMultiplier,
        );
        state.volleyIndex++;
        state.spinAngle += spec.angularStepRad * state.spinDirection;
      }
    }

    return spawnedTotal;
  }

  int _scaledCount(int baseCount, double intensityMultiplier) {
    final scaled =
        (baseCount * difficulty.densityScale * intensityMultiplier).round();
    return scaled < 1 ? 1 : scaled;
  }

  int _fireVolley({
    required EmitterRuntimeState state,
    required double originX,
    required double originY,
    required double playerX,
    required double playerY,
    required BulletPool pool,
    required double intensityMultiplier,
  }) {
    final spec = state.spec;
    final speed = spec.speed * difficulty.speedScale * (0.95 + 0.05 * intensityMultiplier);
    final count = _scaledCount(spec.count, intensityMultiplier);
    final aimAngle = math.atan2(playerY - originY, playerX - originX);
    int spawned = 0;

    void emit(
      double x,
      double y,
      double angle,
      double spd, {
      double angularVel = 0.0,
      int bounces = 0,
      double splitTimer = 0.0,
      int splitCount = 0,
    }) {
      if (pool.spawn(
        x: x,
        y: y,
        vx: math.cos(angle) * spd,
        vy: math.sin(angle) * spd,
        radius: spec.bulletRadius,
        shape: spec.shape,
        colorArgb: spec.colorArgb,
        accel: spec.bulletAccel,
        angularVel: angularVel,
        bouncesLeft: bounces,
        splitTimer: splitTimer,
        splitCount: splitCount,
      )) {
        spawned++;
      }
    }

    switch (spec.kind) {
      case EmitterKind.ring:
        final step = (math.pi * 2) / count;
        final base = spec.aimed ? aimAngle : state.spinAngle;
        final spdFactor =
            (spec.dualSpeedRatio != 1.0 && state.volleyIndex.isOdd)
                ? spec.dualSpeedRatio
                : 1.0;
        for (int i = 0; i < count; i++) {
          emit(originX, originY, base + step * i, speed * spdFactor);
        }

      case EmitterKind.spiral:
        final arms = count.clamp(1, 16);
        final step = (math.pi * 2) / arms;
        for (int i = 0; i < arms; i++) {
          emit(originX, originY, state.spinAngle + step * i, speed);
        }

      case EmitterKind.aimedFan:
        var fanCount = count;
        // Preservar simetría impar en abanicos dirigidos para no abrir hueco central en Fácil (MNT-08).
        if (spec.aimed && spec.count.isOdd && fanCount.isEven) {
          fanCount = fanCount <= 2 ? math.min(spec.count, 3) : fanCount - 1;
        }
        final base = spec.aimed ? aimAngle : math.pi / 2;
        if (fanCount == 1) {
          emit(originX, originY, base, speed);
        } else {
          final start = base - spec.spreadRad * 0.5;
          final step = spec.spreadRad / (fanCount - 1);
          for (int i = 0; i < fanCount; i++) {
            emit(originX, originY, start + step * i, speed);
          }
        }

      case EmitterKind.oscillatingFan:
        final swing = math.sin(state.elapsed * 2.1) * 0.72;
        final base = (spec.aimed ? aimAngle : math.pi / 2) + swing;
        if (count == 1) {
          emit(originX, originY, base, speed);
        } else {
          final start = base - spec.spreadRad * 0.5;
          final step = spec.spreadRad / (count - 1);
          for (int i = 0; i < count; i++) {
            emit(originX, originY, start + step * i, speed);
          }
        }

      case EmitterKind.polygon:
        final sides = spec.polygonSides.clamp(3, 8);
        final perEdge = (count / sides).ceil().clamp(2, 10);
        for (int s = 0; s < sides; s++) {
          final a0 = state.spinAngle + (math.pi * 2 * s) / sides;
          final a1 = state.spinAngle + (math.pi * 2 * (s + 1)) / sides;
          final x0 = math.cos(a0);
          final y0 = math.sin(a0);
          final x1 = math.cos(a1);
          final y1 = math.sin(a1);
          for (int k = 0; k < perEdge; k++) {
            final t = k / perEdge;
            final vx = x0 + (x1 - x0) * t;
            final vy = y0 + (y1 - y0) * t;
            final len = math.sqrt(vx * vx + vy * vy);
            final ang = math.atan2(vy, vx);
            emit(originX, originY, ang, speed * len);
          }
        }

      case EmitterKind.crossGrid:
        // Paredes ortogonales con brechas rítmicas y cobertura completa inferior (MNT-08).
        final lanes = count.clamp(3, 12);
        final horizontalPhase = state.volleyIndex.isEven;
        final offset = (state.volleyIndex % 3) * 14.0;
        if (horizontalPhase) {
          final spacing = ArenaConstants.width / lanes;
          final osc = math.sin(state.spinAngle) * 0.14;
          for (int i = 0; i < lanes; i++) {
            final bx = (i * spacing + offset) % ArenaConstants.width;
            emit(bx, 22.0, math.pi / 2 + osc, speed);
          }
        } else {
          final fromLeft = (state.volleyIndex % 4) == 1;
          final startX = fromLeft ? 8.0 : ArenaConstants.width - 8.0;
          final dirAngle = fromLeft ? 0.30 : (math.pi - 0.30);
          final spacing = (ArenaConstants.height * 0.85) / lanes;
          for (int i = 0; i < lanes; i++) {
            final by = 64.0 + i * spacing + (offset * 0.5);
            emit(startX, by, dirAngle, speed * 0.92);
          }
        }

      case EmitterKind.wallBounce:
        final base = spec.aimed ? aimAngle : math.pi / 2;
        final start = base - spec.spreadRad * 0.5;
        final step = count > 1 ? spec.spreadRad / (count - 1) : 0.0;
        for (int i = 0; i < count; i++) {
          emit(
            originX,
            originY,
            start + step * i,
            speed,
            bounces: spec.bounces > 0 ? spec.bounces : 1,
          );
        }

      case EmitterKind.curlingSpiral:
        final arms = count.clamp(2, 12);
        final step = (math.pi * 2) / arms;
        final curve = (spec.bulletAngularVel != 0.0 ? spec.bulletAngularVel : 0.55) *
            state.spinDirection;
        for (int i = 0; i < arms; i++) {
          emit(
            originX,
            originY,
            state.spinAngle + step * i,
            speed,
            angularVel: curve,
          );
        }

      case EmitterKind.beamLine:
        final rays = count.clamp(2, 10);
        final step = (math.pi * 2) / rays;
        final base = spec.aimed ? aimAngle : state.spinAngle;
        for (int r = 0; r < rays; r++) {
          final ang = base + step * r;
          // Emite un tren de 3 pulsos alineados para simular láser segmentado legible.
          for (int seg = 0; seg < 3; seg++) {
            final d = 14.0 + seg * 12.0;
            emit(
              originX + math.cos(ang) * d,
              originY + math.sin(ang) * d,
              ang,
              speed,
            );
          }
        }

      case EmitterKind.satelliteSpiral:
        final sats = spec.satelliteCount.clamp(2, 4);
        final perSat = (count / sats).ceil().clamp(1, 6);
        final orbitAngle = state.elapsed * 1.15 * state.spinDirection;
        for (int s = 0; s < sats; s++) {
          final sAng = orbitAngle + (math.pi * 2 * s) / sats;
          final sx = (originX + math.cos(sAng) * spec.satelliteRadius)
              .clamp(18.0, ArenaConstants.width - 18.0);
          final sy = (originY + math.sin(sAng) * (spec.satelliteRadius * 0.55))
              .clamp(48.0, 240.0);
          final step = (math.pi * 2) / perSat;
          for (int k = 0; k < perSat; k++) {
            emit(sx, sy, state.spinAngle + sAng + step * k, speed);
          }
        }

      case EmitterKind.splitBurst:
        final step = (math.pi * 2) / count;
        final base = spec.aimed ? aimAngle : state.spinAngle;
        final splitTime = spec.splitAfterSec > 0 ? spec.splitAfterSec : 0.95;
        final splitPieces = spec.splitCount > 0 ? spec.splitCount : 4;
        for (int i = 0; i < count; i++) {
          emit(
            originX,
            originY,
            base + step * i,
            speed,
            splitTimer: splitTime,
            splitCount: splitPieces,
          );
        }
    }

    return spawned;
  }

  /// Calcula la posición objetivo del jefe según su movimiento de fase.
  static ({double x, double y}) computeBossTargetPosition(
    BossMotionKind motion,
    double elapsedSec,
  ) {
    switch (motion) {
      case BossMotionKind.hoverCenter:
        return (
          x: ArenaConstants.width * 0.5 + math.sin(elapsedSec * 0.8) * 18.0,
          y: 124.0 + math.cos(elapsedSec * 1.1) * 8.0,
        );
      case BossMotionKind.swayHorizontal:
        return (
          x: ArenaConstants.width * 0.5 + math.sin(elapsedSec * 0.95) * 105.0,
          y: 120.0 + math.sin(elapsedSec * 1.9) * 14.0,
        );
      case BossMotionKind.figureEight:
        return (
          x: ArenaConstants.width * 0.5 + math.sin(elapsedSec * 0.85) * 100.0,
          y: 132.0 + math.sin(elapsedSec * 1.7) * 34.0,
        );
      case BossMotionKind.orbitTop:
        return (
          x: ArenaConstants.width * 0.5 + math.cos(elapsedSec * 0.9) * 88.0,
          y: 136.0 + math.sin(elapsedSec * 0.9) * 36.0,
        );
      case BossMotionKind.patrolCorners:
        final slot = (elapsedSec ~/ 4.0) % 4;
        return switch (slot) {
          0 => (x: 90.0, y: 108.0),
          1 => (x: 270.0, y: 108.0),
          2 => (x: 245.0, y: 162.0),
          _ => (x: 115.0, y: 162.0),
        };
    }
  }
}
