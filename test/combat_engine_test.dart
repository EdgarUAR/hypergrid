import 'package:flutter_test/flutter_test.dart';
import 'package:hypergrid/domain/content/boss_dialogues.dart';
import 'package:hypergrid/domain/content/stages_catalog.dart';
import 'package:hypergrid/domain/engine/arena_constants.dart';
import 'package:hypergrid/domain/engine/bullet_pool.dart';
import 'package:hypergrid/domain/engine/collision_system.dart';
import 'package:hypergrid/domain/engine/pattern_runner.dart';
import 'package:hypergrid/domain/engine/power_item_pool.dart';
import 'package:hypergrid/domain/engine/score_system.dart';
import 'package:hypergrid/domain/models/difficulty.dart';
import 'package:hypergrid/domain/models/playable_character.dart';
import 'package:hypergrid/domain/models/stage_models.dart';

void main() {
  group('CP-01 y CP-02: Arrastre relativo, límites de arena y modo focus', () {
    test('Recorta la posición del jugador dentro de la arena (RN-01)', () {
      final topLeft = CollisionSystem.clampPlayerPosition(-100, -50);
      expect(topLeft.x, ArenaConstants.playerMinX);
      expect(topLeft.y, ArenaConstants.playerMinY);

      final bottomRight = CollisionSystem.clampPlayerPosition(999, 999);
      expect(bottomRight.x, ArenaConstants.playerMaxX);
      expect(bottomRight.y, ArenaConstants.playerMaxY);
    });

    test('Modo focus reduce desplazamiento al 45 % (RN-05)', () {
      final normal = CollisionSystem.applyRelativeDrag(
        currentX: 180,
        currentY: 500,
        deltaX: 40,
        deltaY: -20,
        sensitivity: 1.0,
        isFocused: false,
      );
      final focused = CollisionSystem.applyRelativeDrag(
        currentX: 180,
        currentY: 500,
        deltaX: 40,
        deltaY: -20,
        sensitivity: 1.0,
        isFocused: true,
      );

      expect(normal.x, closeTo(220.0, 0.001));
      expect(normal.y, closeTo(480.0, 0.001));
      expect(focused.x, closeTo(198.0, 0.001));
      expect(focused.y, closeTo(491.0, 0.001));
    });
  });

  group('CP-03 y CP-04: Hitbox, Graze único e invulnerabilidad', () {
    test('Jerarquía estricta de radios hitbox < visual < graze (RN-02)', () {
      expect(
        ArenaConstants.playerHitboxRadius,
        lessThan(ArenaConstants.playerVisualRadius),
      );
      expect(
        ArenaConstants.playerVisualRadius,
        lessThan(ArenaConstants.playerGrazeRadius),
      );
    });

    test('Cada proyectil enemigo otorga graze como máximo una vez (RN-03)', () {
      final pool = BulletPool(capacity: 10);
      pool.spawn(
        x: 194, // distancia 14 > hitbox(3.2) y <= graze(22)
        y: 500,
        vx: 0,
        vy: 0,
        radius: 4.0,
        shape: BulletShape.orb,
        colorArgb: 0xFF00F0FF,
      );

      final first = CollisionSystem.evaluatePlayerBullets(
        playerX: 180,
        playerY: 500,
        invulnerable: false,
        enemyBullets: pool,
      );
      expect(first.hit, isFalse);
      expect(first.newGrazes, 1);

      final second = CollisionSystem.evaluatePlayerBullets(
        playerX: 180,
        playerY: 500,
        invulnerable: false,
        enemyBullets: pool,
      );
      expect(second.hit, isFalse);
      expect(second.newGrazes, 0);
    });

    test('Impacto directo en hitbox tiene prioridad y respeta invulnerabilidad (RN-04)', () {
      final pool = BulletPool(capacity: 10);
      pool.spawn(
        x: 180,
        y: 500,
        vx: 0,
        vy: 0,
        radius: 4.0,
        shape: BulletShape.orb,
        colorArgb: 0xFFFF2A85,
      );

      final whileInvulnerable = CollisionSystem.evaluatePlayerBullets(
        playerX: 180,
        playerY: 500,
        invulnerable: true,
        enemyBullets: pool,
      );
      expect(whileInvulnerable.hit, isFalse);

      final vulnerable = CollisionSystem.evaluatePlayerBullets(
        playerX: 180,
        playerY: 500,
        invulnerable: false,
        enemyBullets: pool,
      );
      expect(vulnerable.hit, isTrue);
      expect(pool.activeCount, 0);
    });
  });

  group('CP-05: Puntuación, bomba y bono de Spell Card', () {
    test('Capturar Spell Card limpia otorga bono; usar bomba lo anula (RN-06)', () {
      final clean = ScoreSystem(difficulty: Difficulty.normal);
      clean.addPhaseClear(
        stageNumber: 1,
        isSpellCard: true,
        capturedCleanly: true,
        timedOut: false,
      );
      expect(clean.spellCardsCaptured, 1);
      expect(clean.lastBonusPoints, greaterThan(0));

      final bombed = ScoreSystem(difficulty: Difficulty.normal);
      bombed.addPhaseClear(
        stageNumber: 1,
        isSpellCard: true,
        capturedCleanly: false,
        timedOut: false,
      );
      expect(bombed.spellCardsCaptured, 0);
      expect(bombed.lastBonusPoints, 0);
      expect(clean.score, greaterThan(bombed.score));
    });
  });

  group('CP-06, CP-07 y CP-11: 6 escenarios, 36 fases, dificultad y BulletPool', () {
    test('Catálogo contiene exactamente 6 escenarios y 6 jefes × 6 fases (36 fases)', () {
      expect(StagesCatalog.stages.length, 6);
      int totalPhases = 0;
      int totalSpellCards = 0;

      for (int i = 0; i < StagesCatalog.stages.length; i++) {
        final stage = StagesCatalog.stages[i];
        expect(stage.stageNumber, i + 1);
        expect(stage.waveDurationSec, greaterThanOrEqualTo(65.0));
        expect(stage.waves.length, greaterThanOrEqualTo(12));
        expect(stage.waves.any((w) => w.isMiniBoss), isTrue);
        expect(stage.boss.phases.length, 6);

        for (int p = 0; p < 6; p++) {
          final phase = stage.boss.phases[p];
          expect(phase.phaseNumber, p + 1);
          // Alternancia P-03: impar normal, par Spell Card
          expect(phase.isSpellCard, (p + 1).isEven);
          expect(phase.durationSec, inInclusiveRange(35.0, 45.0));
          expect(phase.emitters, isNotEmpty);
          totalPhases++;
          if (phase.isSpellCard) totalSpellCards++;
        }
      }

      expect(totalPhases, 36);
      expect(totalSpellCards, 18);
    });

    test('Todas las 36 fases emiten proyectiles correctamente en PatternRunner', () {
      for (final stage in StagesCatalog.stages) {
        for (final phase in stage.boss.phases) {
          final pool = BulletPool(
            capacity: Difficulty.normal.enemyBulletPoolCapacity,
          );
          final runner = PatternRunner(
            difficulty: Difficulty.normal,
            emitters: phase.emitters,
          );
          int emitted = 0;
          for (int step = 0; step < 120; step++) {
            emitted += runner.update(
              dt: 1 / 60,
              originX: 180,
              originY: 120,
              playerX: 180,
              playerY: 520,
              pool: pool,
            );
            pool.update(1 / 60);
          }
          expect(
            emitted,
            greaterThan(0),
            reason:
                'Escenario ${stage.stageNumber} fase ${phase.phaseNumber} (${phase.title}) no emitió balas',
          );
        }
      }
    });

    test('Capacidad de proyectiles y densidad escalan según dificultad (D-02, RN-08, MNT-11)',
        () {
      expect(Difficulty.easy.enemyBulletPoolCapacity, 300);
      expect(Difficulty.normal.enemyBulletPoolCapacity, 500);
      expect(Difficulty.hard.enemyBulletPoolCapacity, 800);
      expect(Difficulty.lunatic.enemyBulletPoolCapacity, 1100);
      expect(Difficulty.hard.revengeBulletsCount, 0);
      expect(Difficulty.lunatic.revengeBulletsCount, 3);

      int simulatePhase(Difficulty diff) {
        final phase = StagesCatalog.byNumber(1).boss.phases[1];
        final pool = BulletPool(capacity: diff.enemyBulletPoolCapacity);
        final runner = PatternRunner(difficulty: diff, emitters: phase.emitters);
        int total = 0;
        for (int i = 0; i < 180; i++) {
          total += runner.update(
            dt: 1 / 60,
            originX: 180,
            originY: 120,
            playerX: 180,
            playerY: 520,
            pool: pool,
          );
          pool.update(1 / 60);
        }
        return total;
      }

      final easyTotal = simulatePhase(Difficulty.easy);
      final normalTotal = simulatePhase(Difficulty.normal);
      final hardTotal = simulatePhase(Difficulty.hard);
      final lunaticTotal = simulatePhase(Difficulty.lunatic);

      expect(easyTotal, lessThan(normalTotal));
      expect(normalTotal, lessThan(hardTotal));
      expect(hardTotal, lessThan(lunaticTotal));
    });

    test('BulletPool reutiliza ranuras y respeta capacidad fija sin desbordar (RNF-02)', () {
      final pool = BulletPool(capacity: Difficulty.easy.enemyBulletPoolCapacity);
      int spawned = 0;
      for (int i = 0; i < 400; i++) {
        if (pool.spawn(
          x: 180,
          y: 200,
          vx: 0,
          vy: 100,
          radius: 4.0,
          shape: BulletShape.orb,
          colorArgb: 0xFF00F0FF,
        )) {
          spawned++;
        }
      }
      expect(spawned, 300);
      expect(pool.activeCount, 300);

      final cleared = pool.clearAll();
      expect(cleared, 300);
      expect(pool.activeCount, 0);

      expect(
        pool.spawn(
          x: 180,
          y: 200,
          vx: 0,
          vy: 100,
          radius: 4.0,
          shape: BulletShape.orb,
          colorArgb: 0xFF00F0FF,
        ),
        isTrue,
      );
      expect(pool.activeCount, 1);
    });

    test('PowerItemPool atrae ítems en Focus/línea superior y otorga bono en 4.00 (MNT-07)',
        () {
      final pool = PowerItemPool(capacity: 16);
      pool.spawn(x: 180, y: 260, vx: 0, vy: 0, isLarge: true);
      expect(pool.activeCount, 1);

      // Distancia 80 > radio normal (64), pero <= radio Focus (115): debe magnetizarse
      final r1 = pool.updateAndCollect(
        dt: 0.05,
        playerX: 180,
        playerY: 340,
        isFocused: true,
        currentPower: ArenaConstants.minPower,
      );
      expect(r1.collectedCount, 0);
      expect(pool.slots.first.magnetized, isTrue);

      // Avanzar hasta recoger
      double collectedPower = 0.0;
      for (int i = 0; i < 15; i++) {
        final step = pool.updateAndCollect(
          dt: 0.05,
          playerX: 180,
          playerY: 340,
          isFocused: true,
          currentPower: ArenaConstants.minPower,
        );
        collectedPower += step.gainedPower;
        if (pool.activeCount == 0) break;
      }
      expect(pool.activeCount, 0);
      expect(collectedPower, closeTo(ArenaConstants.powerDropLarge, 0.001));

      // Recolección al máximo (4.00) debe otorgar bono de puntos
      pool.spawn(x: 180, y: 340, vx: 0, vy: 0, isLarge: false);
      final atMax = pool.updateAndCollect(
        dt: 0.016,
        playerX: 180,
        playerY: 340,
        isFocused: false,
        currentPower: ArenaConstants.maxPower,
      );
      expect(atMax.collectedCount, 1);
      expect(atMax.gainedPower, 0.0);
      expect(atMax.bonusScore, 500);
    });

    test('Auditoría de cobertura inferior en las 36 fases (sin puntos ciegos, MNT-08)',
        () {
      const testSpots = [
        (name: 'izquierda', x: 52.0, y: 595.0),
        (name: 'centro', x: 180.0, y: 595.0),
        (name: 'derecha', x: 308.0, y: 595.0),
      ];
      const threatRadiusSq = 26.0 * 26.0;

      final failures = <String>[];
      for (final difficulty in [Difficulty.easy, Difficulty.normal]) {
        for (final stage in StagesCatalog.stages) {
          for (final phase in stage.boss.phases) {
            for (final spot in testSpots) {
              final pool = BulletPool(
                capacity: difficulty.enemyBulletPoolCapacity,
              );
              final runner = PatternRunner(
                difficulty: difficulty,
                emitters: phase.emitters,
              );
              bool reached = false;

              for (int step = 0; step < 720; step++) {
                final elapsed = step / 60.0;
                final bossPos = PatternRunner.computeBossTargetPosition(
                  phase.motion,
                  elapsed,
                );
                runner.update(
                  dt: 1 / 60,
                  originX: bossPos.x,
                  originY: bossPos.y,
                  playerX: spot.x,
                  playerY: spot.y,
                  pool: pool,
                );
                pool.update(1 / 60);

                for (int i = 0; i < pool.capacity; i++) {
                  final b = pool.slots[i];
                  if (!b.active) continue;
                  final dx = b.x - spot.x;
                  final dy = b.y - spot.y;
                  if (dx * dx + dy * dy <= threatRadiusSq) {
                    reached = true;
                    break;
                  }
                }
                if (reached) break;
              }

              if (!reached) {
                failures.add(
                  'Acto ${stage.stageNumber} F${phase.phaseNumber} (${phase.title}) [${difficulty.label}] @ ${spot.name}',
                );
              }
            }
          }
        }
      }

      expect(
        failures,
        isEmpty,
        reason: 'Puntos ciegos detectados:\n${failures.join('\n')}',
      );
    });

    test('Catálogo de diálogos cubre los 36 pares (6 actos × 6 personajes) y 18 Spell Cards (MNT-17)',
        () {
      int spellCount = 0;
      for (final stage in StagesCatalog.stages) {
        spellCount += stage.boss.phases.where((p) => p.isSpellCard).length;
        for (final character in PlayableCharacter.values) {
          final lines = BossDialoguesCatalog.linesFor(
            stageNumber: stage.stageNumber,
            character: character,
          );
          expect(lines, hasLength(3));
          for (final line in lines) {
            expect(line.speaker.trim(), isNotEmpty);
            expect(line.text.trim(), isNotEmpty);
          }
          expect(lines.any((l) => l.isBoss), isTrue);
          expect(lines.any((l) => !l.isBoss), isTrue);
        }
      }
      expect(spellCount, 18);
    });
  });
}
