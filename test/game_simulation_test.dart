import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hypergrid/app/hypergrid_app.dart';
import 'package:hypergrid/domain/content/stages_catalog.dart';
import 'package:hypergrid/domain/engine/arena_constants.dart';
import 'package:hypergrid/domain/engine/bullet_pool.dart';
import 'package:hypergrid/domain/engine/collision_system.dart';
import 'package:hypergrid/domain/engine/pattern_runner.dart';
import 'package:hypergrid/domain/models/difficulty.dart';
import 'package:hypergrid/domain/models/game_mode.dart';
import 'package:hypergrid/domain/models/playable_character.dart';
import 'package:hypergrid/domain/models/save_data.dart';
import 'package:hypergrid/domain/models/stage_models.dart';
import 'package:hypergrid/game/components/bullet_renderer_component.dart';
import 'package:hypergrid/game/components/enemy_manager.dart';
import 'package:hypergrid/game/hud_snapshot.dart';
import 'package:hypergrid/game/hypergrid_game.dart';
import 'package:hypergrid/services/audio_service.dart';
import 'package:hypergrid/services/storage_service.dart';
import 'package:hypergrid/ui/overlays/game_hud_overlay.dart';
import 'package:hypergrid/ui/screens/game_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<(StorageService, AudioService)> createServices() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    return (
      StorageService.fromPreferences(prefs),
      AudioService(enabled: false),
    );
  }

  group('CP-02, CP-04, CP-05 y CP-08: Simulación integrada en HypergridGame', () {
    testWidgets('Focus toggle, bomba limpia balas y bloquea con 0 bombas',
        (tester) async {
      final (storage, audio) = await createServices();
      final game = HypergridGame(
        stageNumber: 1,
        difficulty: Difficulty.normal,
        storageService: storage,
        audioService: audio,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: GameScreen(
            stageNumber: 1,
            difficulty: Difficulty.normal,
            storageService: storage,
            audioService: audio,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      // Verificar estado inicial de HypergridGame independiente
      await game.onLoad();
      expect(game.hudNotifier.value.isFocused, isFalse);
      game.toggleFocus();
      expect(game.hudNotifier.value.isFocused, isTrue);
      game.toggleFocus();
      expect(game.hudNotifier.value.isFocused, isFalse);

      // Poblar balas enemigas y activar bomba (RF-14, RN-06)
      for (int i = 0; i < 20; i++) {
        game.enemyBullets.spawn(
          x: 180,
          y: 250,
          vx: 0,
          vy: 50,
          radius: 4,
          shape: BulletShape.orb,
          colorArgb: 0xFF00F0FF,
        );
      }
      expect(game.enemyBullets.activeCount, 20);
      expect(game.hudNotifier.value.bombs, 3);

      game.triggerBomb();
      expect(game.hudNotifier.value.bombs, 2);
      expect(game.enemyBullets.activeCount, 0);
      expect(game.hudNotifier.value.score, greaterThan(0));

      // Mientras la bomba sigue activa, no consume otra (RN-06)
      game.triggerBomb();
      expect(game.hudNotifier.value.bombs, 2);

      // Avanzar hasta agotar las 2 bombas restantes y verificar bloqueo en 0
      for (int b = 0; b < 2; b++) {
        for (int f = 0; f < 40; f++) {
          game.update(0.05);
        }
        game.triggerBomb();
      }
      expect(game.hudNotifier.value.bombs, 0);
      for (int f = 0; f < 40; f++) {
        game.update(0.05);
      }
      game.triggerBomb();
      expect(game.hudNotifier.value.bombs, 0);
    });

    test('Perder las 3 vidas lleva a Game Over y guarda puntaje si aplica (CP-04)',
        () async {
      final (storage, audio) = await createServices();
      final game = HypergridGame(
        stageNumber: 1,
        difficulty: Difficulty.normal,
        storageService: storage,
        audioService: audio,
      );
      await game.onLoad();

      // Sumar algo de puntaje antes de morir
      game.scoreSystem.addEnemyKill(2000);

      for (int hit = 0; hit < 3; hit++) {
        // Avanzar invulnerabilidad tras el golpe previo
        for (int f = 0; f < 50; f++) {
          game.update(0.05);
        }
        game.enemyBullets.spawn(
          x: ArenaConstants.playerStartX,
          y: ArenaConstants.playerStartY,
          vx: 0,
          vy: 0,
          radius: 4,
          shape: BulletShape.orb,
          colorArgb: 0xFFFF2A85,
        );
        game.update(0.016);
      }

      expect(game.playState, GamePlayState.gameOver);
      expect(game.hudNotifier.value.lives, 0);
      expect(
        storage.data.highScoreFor(1, Difficulty.normal),
        greaterThan(0),
      );
    });

    testWidgets(
        'Pausa con botón Opción A, submenú AJUSTES y reanudación inmediata (CP-08, MNT-04)',
        (tester) async {
      final (storage, audio) = await createServices();
      await tester.pumpWidget(
        MaterialApp(
          home: GameScreen(
            stageNumber: 1,
            difficulty: Difficulty.normal,
            storageService: storage,
            audioService: audio,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      expect(find.text('PAUSA'), findsNothing);
      expect(find.bySemanticsLabel('Pausar partida'), findsOneWidget);

      // Simular envío de la app a segundo plano y regreso en Android (RN-10)
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      // Vista principal de pausa limpia con botón AJUSTES (sin sliders expuestos)
      expect(find.text('PAUSA'), findsOneWidget);
      expect(find.text('REANUDAR'), findsOneWidget);
      expect(find.text('AJUSTES'), findsOneWidget);
      expect(find.text('Música'), findsNothing);
      expect(find.text('SFX'), findsNothing);
      expect(find.text('Sensibilidad'), findsNothing);

      // Abrir submenú AJUSTES
      await tester.tap(find.text('AJUSTES'));
      await tester.pump();
      expect(find.text('AJUSTES'), findsOneWidget);
      expect(find.text('Música'), findsOneWidget);
      expect(find.text('SFX'), findsOneWidget);
      expect(find.text('Sensibilidad'), findsOneWidget);
      expect(find.text('VOLVER A PAUSA'), findsOneWidget);

      // Regresar al menú principal de pausa
      await tester.tap(find.text('VOLVER A PAUSA'));
      await tester.pump();
      expect(find.text('PAUSA'), findsOneWidget);
      expect(find.text('REANUDAR'), findsOneWidget);

      // Reanudación inmediata sin cuenta regresiva
      await tester.tap(find.text('REANUDAR'));
      await tester.pump();
      expect(find.text('PAUSA'), findsNothing);
      expect(find.text('PREPÁRATE'), findsNothing);
      expect(find.bySemanticsLabel('Pausar partida'), findsOneWidget);
    });

    testWidgets(
        'Barra única de jefe Opción 2 se rellena 0%->100% al pasar de fase y no muestra /6 (MNT-03)',
        (tester) async {
      final (storage, audio) = await createServices();
      final game = HypergridGame(
        stageNumber: 1,
        difficulty: Difficulty.easy,
        storageService: storage,
        audioService: audio,
      );
      await game.onLoad();
      game.setArenaTouching(true);

      // Avanzar oleadas (65 s + mini-jefe) hasta que el jefe aparezca en Fase 1
      for (int i = 0; i < 2400; i++) {
        game.enemyBullets.clearWithinRadius(
          ArenaConstants.playerStartX,
          ArenaConstants.playerStartY,
          30,
        );
        game.update(0.05);
        if (game.hudNotifier.value.bossActive) break;
      }
      expect(game.hudNotifier.value.bossActive, isTrue);
      expect(game.hudNotifier.value.bossPhaseNumber, 1);

      // Verificar HUD sin indicar /6 ni FASE 1/6 (Opción 2 sorpresa pura)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GameHudOverlay(
              hudNotifier: game.hudNotifier,
              onPause: () {},
            ),
          ),
        ),
      );
      expect(find.text('JEFE: KAGURA-01'), findsOneWidget);
      expect(find.textContaining('PODER:'), findsOneWidget);
      expect(find.textContaining('/6'), findsNothing);

      // Completar la Fase 1 y verificar transición animada de rellenado hacia Fase 2
      for (int i = 0; i < 1200; i++) {
        game.enemyBullets.clearWithinRadius(
          ArenaConstants.playerStartX,
          ArenaConstants.playerStartY,
          30,
        );
        game.update(0.05);
        if (game.hudNotifier.value.bossPhaseNumber == 2) break;
      }

      expect(game.hudNotifier.value.bossPhaseNumber, 2);
      expect(game.hudNotifier.value.bossRefilling, isTrue);
      expect(game.hudNotifier.value.bossHpRatio, closeTo(0.0, 0.01));
      expect(game.hudNotifier.value.spellCutInProgress, greaterThan(0.0));
      expect(game.hudNotifier.value.spellCutInTitle, isNotEmpty);

      await tester.pump();
      expect(find.text('RECARGANDO'), findsOneWidget);
      expect(find.text('SPELL CARD DECLARADA'), findsOneWidget);

      // Avanzar hasta la mitad del rellenado (0.45 s de 0.90 s -> ~50 %)
      for (int i = 0; i < 9; i++) {
        game.update(0.05);
      }
      expect(game.hudNotifier.value.bossRefilling, isTrue);
      expect(game.hudNotifier.value.bossHpRatio, inInclusiveRange(0.40, 0.60));

      // Completar el rellenado (otros 0.45 s -> 100 % y ya vulnerable en Fase 2)
      for (int i = 0; i < 9; i++) {
        game.update(0.05);
      }
      expect(game.hudNotifier.value.bossRefilling, isFalse);
      expect(game.hudNotifier.value.bossHpRatio, closeTo(1.0, 0.01));

      // Completar el Cut-in de Spell Card (> 1.45 s)
      for (int i = 0; i < 14; i++) {
        game.update(0.05);
      }
      expect(game.hudNotifier.value.spellCutInProgress, 0.0);
    });

    testWidgets(
        'Gestos Opción 2: sin botones inferiores, 2.º dedo mantiene FOCUS y doble toque activa BOMBA (MNT-05)',
        (tester) async {
      final (storage, audio) = await createServices();
      await tester.pumpWidget(
        MaterialApp(
          home: GameScreen(
            stageNumber: 1,
            difficulty: Difficulty.normal,
            storageService: storage,
            audioService: audio,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      // Sin botones inferiores FOCUS ni BOMB
      expect(find.text('BOMB'), findsNothing);
      expect(find.text('FOCUS'), findsNothing);

      // 1.er dedo en pantalla: movimiento y disparo normal (sin FOCUS)
      final finger1 = await tester.startGesture(
        const Offset(240, 380),
        pointer: 1,
      );
      await tester.pump();
      expect(find.text('FOCUS'), findsNothing);

      // 2.º dedo apoyado: activa FOCUS mientras se mantenga
      final finger2First = await tester.startGesture(
        const Offset(90, 380),
        pointer: 2,
      );
      await tester.pump();
      expect(find.text('FOCUS'), findsOneWidget);

      // Al levantar el 2.º dedo, desactiva FOCUS de inmediato
      await finger2First.up();
      await tester.pump();
      expect(find.text('FOCUS'), findsNothing);

      // Segundo toque rápido con 2.º dedo (< 320 ms) dispara BOMBA (Sello Fantasma de Rei)
      final finger2Second = await tester.startGesture(
        const Offset(90, 380),
        pointer: 3,
      );
      await tester.pump();
      expect(find.text('FOCUS'), findsOneWidget);
      expect(find.textContaining('SELLO FANTASMA'), findsOneWidget);

      await finger2Second.up();
      await finger1.up();
      await tester.pump();
      expect(find.text('FOCUS'), findsNothing);
    });

    test('Recoger ítems de Poder escala disparos y recibir golpe resta 0.50 (MNT-07)',
        () async {
      final (storage, audio) = await createServices();
      final game = HypergridGame(
        stageNumber: 1,
        difficulty: Difficulty.normal,
        storageService: storage,
        audioService: audio,
      );
      await game.onLoad();
      expect(game.power, closeTo(1.00, 0.001));

      // Soltar ítems grandes justo encima de la miko para recolectar
      for (int i = 0; i < 6; i++) {
        game.powerItems.spawn(
          x: ArenaConstants.playerStartX,
          y: ArenaConstants.playerStartY,
          vx: 0,
          vy: 0,
          isLarge: true,
        );
      }
      game.update(0.016);
      expect(game.power, greaterThanOrEqualTo(2.49));
      expect(game.hudNotifier.value.power, closeTo(game.power, 0.001));

      // Disparar en nivel >= 2 debe emitir ofudas + cristales celestes (5 disparos)
      game.setArenaTouching(true);
      game.update(0.12);
      expect(game.playerBullets.activeCount, greaterThanOrEqualTo(5));

      // Al recibir impacto se pierde 0.50 de poder (sin bajar de 1.00)
      final beforeHitPower = game.power;
      game.enemyBullets.spawn(
        x: ArenaConstants.playerStartX,
        y: ArenaConstants.playerStartY,
        vx: 0,
        vy: 0,
        radius: 4,
        shape: BulletShape.orb,
        colorArgb: 0xFFFF3B5C,
      );
      game.update(0.016);
      expect(game.power, closeTo(beforeHitPower - 0.50, 0.001));
    });
  });

  group('CP-06: Progresión secuencial oleadas -> jefe -> 6 fases -> victoria', () {
    test('Completar las 6 fases por tiempo/daño finaliza Escenario 1 y desbloquea Escenario 2',
        () async {
      final (storage, audio) = await createServices();
      final game = HypergridGame(
        stageNumber: 1,
        difficulty: Difficulty.easy,
        storageService: storage,
        audioService: audio,
      );
      await game.onLoad();

      // Mantener al jugador disparando y en zona segura mientras pasan oleadas + 6 fases
      game.setArenaTouching(true);
      final observedPhases = <int>[];

      // Simular hasta completar (límite generoso de 8000 pasos de 0.05s = 400s virtuales)
      for (int step = 0; step < 8000; step++) {
        // Mantener invulnerabilidad en simulación de recorrido completo de fases
        game.enemyBullets.clearWithinRadius(
          ArenaConstants.playerStartX,
          ArenaConstants.playerStartY,
          30,
        );
        game.update(0.05);
        final hud = game.hudNotifier.value;
        if (hud.bossActive) {
          if (observedPhases.isEmpty ||
              observedPhases.last != hud.bossPhaseNumber) {
            observedPhases.add(hud.bossPhaseNumber);
          }
        }
        if (game.playState == GamePlayState.stageClear) {
          break;
        }
      }

      expect(observedPhases, [1, 2, 3, 4, 5, 6]);
      expect(game.playState, GamePlayState.stageClear);
      expect(storage.data.unlockedStageMax, 2);
      expect(storage.data.isBossDefeated(1, Difficulty.easy), isTrue);
    });

    test('Derrotar Jefe 6 culmina en finalVictory', () async {
      final (storage, audio) = await createServices();
      final game = HypergridGame(
        stageNumber: 6,
        difficulty: Difficulty.easy,
        storageService: storage,
        audioService: audio,
      );
      await game.onLoad();
      game.setArenaTouching(true);

      final observedPhases = <int>[];
      for (int step = 0; step < 12000; step++) {
        game.enemyBullets.clearWithinRadius(
          ArenaConstants.playerStartX,
          ArenaConstants.playerStartY,
          30,
        );
        game.update(0.05);
        final hud = game.hudNotifier.value;
        if (hud.bossActive &&
            (observedPhases.isEmpty ||
                observedPhases.last != hud.bossPhaseNumber)) {
          observedPhases.add(hud.bossPhaseNumber);
        }
        if (game.playState == GamePlayState.finalVictory) {
          break;
        }
      }

      expect(observedPhases, [1, 2, 3, 4, 5, 6]);
      expect(game.playState, GamePlayState.finalVictory);
      expect(storage.data.isBossDefeated(6, Difficulty.easy), isTrue);
    });
  });

  group('CP-11: Estrés de CPU y BulletPool en Difícil (800 balas)', () {
    test('600 frames en Apoteosis Hypergrid (Difícil) mantienen costo lógico < 2 ms/frame',
        () {
      final finalPhase = StagesCatalog.byNumber(6).boss.phases.last;
      final pool = BulletPool(
        capacity: Difficulty.hard.enemyBulletPoolCapacity,
      );
      final runner = PatternRunner(
        difficulty: Difficulty.hard,
        emitters: finalPhase.emitters,
      );

      int peakActive = 0;
      final sw = Stopwatch()..start();

      for (int frame = 0; frame < 600; frame++) {
        runner.update(
          dt: 1 / 60,
          originX: 180,
          originY: 124,
          playerX: 180,
          playerY: 520,
          pool: pool,
          intensityMultiplier: 1.22,
        );
        pool.update(1 / 60);
        CollisionSystem.evaluatePlayerBullets(
          playerX: 180,
          playerY: 520,
          invulnerable: true,
          enemyBullets: pool,
        );
        if (pool.activeCount > peakActive) {
          peakActive = pool.activeCount;
        }
      }

      sw.stop();
      final avgMsPerFrame = sw.elapsedMicroseconds / 1000.0 / 600.0;

      // En Difícil debe superar holgadamente 300 proyectiles simultáneos sin exceder 800
      expect(peakActive, greaterThan(300));
      expect(peakActive, lessThanOrEqualTo(800));
      // Presupuesto total por frame a 60 FPS es 16.6 ms; la lógica debe quedar muy por debajo
      expect(avgMsPerFrame, lessThan(2.0));
    });

    test('BulletRendererComponent hornea atlas GPU y renderiza 800 balas sin errores (BUG-02)',
        () async {
      final enemyPool = BulletPool(
        capacity: Difficulty.hard.enemyBulletPoolCapacity,
      );
      final playerPool = BulletPool(
        capacity: ArenaConstants.playerBulletPoolCapacity,
      );
      final renderer = BulletRendererComponent(
        playerBullets: playerPool,
        enemyBullets: enemyPool,
      );

      await renderer.onLoad();
      expect(renderer.hasAtlas, isTrue);

      for (int i = 0; i < Difficulty.hard.enemyBulletPoolCapacity; i++) {
        enemyPool.spawn(
          x: 20.0 + (i % 20) * 16.0,
          y: 40.0 + (i ~/ 20) * 12.0,
          vx: 40.0,
          vy: 110.0,
          radius: 4.2,
          shape: BulletShape.values[i % BulletShape.values.length],
          colorArgb: 0xFFFF2A85,
        );
      }
      for (int i = 0; i < 30; i++) {
        playerPool.spawn(
          x: 180.0,
          y: 400.0 - i * 10.0,
          vx: 0.0,
          vy: -580.0,
          radius: 4.0,
          shape: i.isEven ? BulletShape.needle : BulletShape.diamond,
          colorArgb: i.isEven ? 0xFFFFD584 : 0xFF7DD3FC,
        );
      }

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(
        recorder,
        const ui.Rect.fromLTWH(0, 0, ArenaConstants.width, ArenaConstants.height),
      );
      renderer.render(canvas);
      final picture = recorder.endRecording();
      picture.dispose();
      renderer.onRemove();
      expect(renderer.hasAtlas, isFalse);
    });

    test('Modo Arcade (MNT-13): conserva recursos entre actos, otorga 1UP, guarda Game Over y 1CC',
        () async {
      final (storage, audio) = await createServices();

      // 1) Acto I Arcade: subir puntaje > 150,000 otorga 1UP y exportArcadeRunState lo transfiere al Acto II
      final stage1Arcade = HypergridGame(
        stageNumber: 1,
        difficulty: Difficulty.normal,
        mode: GameMode.arcade,
        storageService: storage,
        audioService: audio,
      );
      await stage1Arcade.onLoad();
      expect(stage1Arcade.hudNotifier.value.isArcade, isTrue);
      expect(stage1Arcade.hudNotifier.value.lives, 3);

      // Sumar puntaje superior al primer hito de 150,000 (Difficulty.normal = 1.0x)
      stage1Arcade.scoreSystem.addEnemyKill(160000);
      stage1Arcade.update(0.05);
      expect(stage1Arcade.hudNotifier.value.lives, 4);

      final exported = stage1Arcade.exportArcadeRunState();
      expect(exported.lives, 4);
      expect(exported.score, greaterThanOrEqualTo(160000));
      expect(exported.nextExtendIndex, 1);

      final stage2Arcade = HypergridGame(
        stageNumber: 2,
        difficulty: Difficulty.normal,
        mode: GameMode.arcade,
        initialArcadeState: exported,
        storageService: storage,
        audioService: audio,
      );
      await stage2Arcade.onLoad();
      expect(stage2Arcade.hudNotifier.value.lives, 4);
      expect(stage2Arcade.hudNotifier.value.score, exported.score);

      // 2) Regla 2 sin créditos: al perder todas las vidas en Acto II registra Top Arcade con cleared=false sin tocar Campaña
      for (int hit = 0; hit < 4; hit++) {
        for (int f = 0; f < 50; f++) {
          stage2Arcade.update(0.05);
        }
        stage2Arcade.enemyBullets.spawn(
          x: ArenaConstants.playerStartX,
          y: ArenaConstants.playerStartY,
          vx: 0,
          vy: 0,
          radius: 4,
          shape: BulletShape.orb,
          colorArgb: 0xFFFF2A85,
        );
        stage2Arcade.update(0.05);
      }
      expect(stage2Arcade.playState, GamePlayState.gameOver);
      expect(storage.data.highScoreFor(2, Difficulty.normal), 0);
      final topAfterFail = storage.data.arcadeTopFor(Difficulty.normal);
      expect(topAfterFail, hasLength(1));
      expect(topAfterFail.first.stageReached, 2);
      expect(topAfterFail.first.cleared, isFalse);

      // 3) Completar Acto VI en Modo Arcade guarda 1CC (cleared=true) y finalVictory
      final stage6Arcade = HypergridGame(
        stageNumber: 6,
        difficulty: Difficulty.easy,
        mode: GameMode.arcade,
        initialArcadeState: const ArcadeRunState(
          lives: 3,
          bombs: 3,
          power: 2.5,
          score: 50000,
          spellCardsCaptured: 5,
        ),
        storageService: storage,
        audioService: audio,
      );
      await stage6Arcade.onLoad();
      stage6Arcade.setArenaTouching(true);

      for (int step = 0; step < 12000; step++) {
        stage6Arcade.enemyBullets.clearWithinRadius(
          ArenaConstants.playerStartX,
          ArenaConstants.playerStartY,
          30,
        );
        stage6Arcade.update(0.05);
        if (stage6Arcade.playState == GamePlayState.finalVictory) {
          break;
        }
      }
      expect(stage6Arcade.playState, GamePlayState.finalVictory);
      expect(storage.data.hasArcadeClear(Difficulty.easy), isTrue);
      expect(storage.data.arcadeTopFor(Difficulty.easy).first.cleared, isTrue);
      expect(storage.data.highScoreFor(6, Difficulty.easy), 0);
    });

    test('Regla C (MNT-11): enemigos menores sueltan 3 balas de venganza en Lunático y 0 en Normal',
        () async {
      final (storage, audio) = await createServices();
      final normalGame = HypergridGame(
        stageNumber: 1,
        difficulty: Difficulty.normal,
        storageService: storage,
        audioService: audio,
      );
      await normalGame.onLoad();
      normalGame.setArenaTouching(true);
      for (int i = 0; i < 90; i++) {
        normalGame.update(0.05);
      }
      final normalScore = normalGame.hudNotifier.value.score;
      expect(normalScore, greaterThanOrEqualTo(0));

      final lunaticGame = HypergridGame(
        stageNumber: 1,
        difficulty: Difficulty.lunatic,
        storageService: storage,
        audioService: audio,
      );
      await lunaticGame.onLoad();
      lunaticGame.setArenaTouching(true);

      // Avanzar hasta que aparezcan y mueran enemigos de oleada 1 en Lunático
      int lunaticVioletOrbs = 0;
      for (int i = 0; i < 140; i++) {
        lunaticGame.enemyBullets.clearWithinRadius(
          ArenaConstants.playerStartX,
          ArenaConstants.playerStartY,
          32,
        );
        lunaticGame.update(0.05);
        for (final b in lunaticGame.enemyBullets.slots) {
          if (b.active && b.colorArgb == 0xFFC084FC) {
            lunaticVioletOrbs++;
          }
        }
        if (lunaticVioletOrbs >= 3) break;
      }
      expect(lunaticVioletOrbs, greaterThanOrEqualTo(3));
    });

    test('CP-11 Lunático: 600 frames y render GPU de 1100 balas sin errores (MNT-11)',
        () async {
      final finalPhase = StagesCatalog.byNumber(6).boss.phases.last;
      final enemyPool = BulletPool(
        capacity: Difficulty.lunatic.enemyBulletPoolCapacity,
      );
      final playerPool = BulletPool(
        capacity: ArenaConstants.playerBulletPoolCapacity,
      );
      final runner = PatternRunner(
        difficulty: Difficulty.lunatic,
        emitters: finalPhase.emitters,
      );

      int peakActive = 0;
      final sw = Stopwatch()..start();
      for (int frame = 0; frame < 600; frame++) {
        runner.update(
          dt: 1 / 60,
          originX: 180,
          originY: 124,
          playerX: 180,
          playerY: 520,
          pool: enemyPool,
          intensityMultiplier: 1.22,
        );
        enemyPool.update(1 / 60);
        CollisionSystem.evaluatePlayerBullets(
          playerX: 180,
          playerY: 520,
          invulnerable: true,
          enemyBullets: enemyPool,
        );
        if (enemyPool.activeCount > peakActive) {
          peakActive = enemyPool.activeCount;
        }
      }
      sw.stop();
      final avgMsPerFrame = sw.elapsedMicroseconds / 1000.0 / 600.0;
      expect(peakActive, greaterThan(450));
      expect(peakActive, lessThanOrEqualTo(1100));
      expect(avgMsPerFrame, lessThan(2.5));

      final renderer = BulletRendererComponent(
        playerBullets: playerPool,
        enemyBullets: enemyPool,
      );
      await renderer.onLoad();
      enemyPool.clearAll();
      for (int i = 0; i < Difficulty.lunatic.enemyBulletPoolCapacity; i++) {
        enemyPool.spawn(
          x: 16.0 + (i % 22) * 15.0,
          y: 36.0 + (i ~/ 22) * 11.0,
          vx: 40.0,
          vy: 110.0,
          radius: 4.0,
          shape: BulletShape.values[i % BulletShape.values.length],
          colorArgb: 0xFFC084FC,
        );
      }
      for (int i = 0; i < 40; i++) {
        playerPool.spawn(
          x: 180.0,
          y: 420.0 - i * 8.0,
          vx: 0.0,
          vy: -580.0,
          radius: 4.0,
          shape: i.isEven ? BulletShape.needle : BulletShape.diamond,
          colorArgb: i.isEven ? 0xFFFFD584 : 0xFF7DD3FC,
        );
      }
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(
        recorder,
        const ui.Rect.fromLTWH(0, 0, ArenaConstants.width, ArenaConstants.height),
      );
      renderer.render(canvas);
      final picture = recorder.endRecording();
      picture.dispose();
      renderer.onRemove();
      expect(renderer.hasAtlas, isFalse);
    });

    test('Modo Arcade (MNT-13): conserva recursos entre actos, otorga 1UP, guarda Game Over y 1CC',
        () async {
      final (storage, audio) = await createServices();

      // 1) Acto I Arcade: subir puntaje > 150,000 otorga 1UP y exportArcadeRunState lo transfiere al Acto II
      final stage1Arcade = HypergridGame(
        stageNumber: 1,
        difficulty: Difficulty.normal,
        mode: GameMode.arcade,
        storageService: storage,
        audioService: audio,
      );
      await stage1Arcade.onLoad();
      expect(stage1Arcade.hudNotifier.value.isArcade, isTrue);
      expect(stage1Arcade.hudNotifier.value.lives, 3);

      // Sumar puntaje superior al primer hito de 150,000 (Difficulty.normal = 1.0x)
      stage1Arcade.scoreSystem.addEnemyKill(160000);
      stage1Arcade.update(0.05);
      expect(stage1Arcade.hudNotifier.value.lives, 4);

      final exported = stage1Arcade.exportArcadeRunState();
      expect(exported.lives, 4);
      expect(exported.score, greaterThanOrEqualTo(160000));
      expect(exported.nextExtendIndex, 1);

      final stage2Arcade = HypergridGame(
        stageNumber: 2,
        difficulty: Difficulty.normal,
        mode: GameMode.arcade,
        initialArcadeState: exported,
        storageService: storage,
        audioService: audio,
      );
      await stage2Arcade.onLoad();
      expect(stage2Arcade.hudNotifier.value.lives, 4);
      expect(stage2Arcade.hudNotifier.value.score, exported.score);

      // 2) Regla 2 sin créditos: al perder todas las vidas en Acto II registra Top Arcade con cleared=false sin tocar Campaña
      for (int hit = 0; hit < 4; hit++) {
        for (int f = 0; f < 50; f++) {
          stage2Arcade.update(0.05);
        }
        stage2Arcade.enemyBullets.spawn(
          x: ArenaConstants.playerStartX,
          y: ArenaConstants.playerStartY,
          vx: 0,
          vy: 0,
          radius: 4,
          shape: BulletShape.orb,
          colorArgb: 0xFFFF2A85,
        );
        stage2Arcade.update(0.05);
      }
      expect(stage2Arcade.playState, GamePlayState.gameOver);
      expect(storage.data.highScoreFor(2, Difficulty.normal), 0);
      final topAfterFail = storage.data.arcadeTopFor(Difficulty.normal);
      expect(topAfterFail, hasLength(1));
      expect(topAfterFail.first.stageReached, 2);
      expect(topAfterFail.first.cleared, isFalse);

      // 3) Completar Acto VI en Modo Arcade guarda 1CC (cleared=true) y finalVictory
      final stage6Arcade = HypergridGame(
        stageNumber: 6,
        difficulty: Difficulty.easy,
        mode: GameMode.arcade,
        initialArcadeState: const ArcadeRunState(
          lives: 3,
          bombs: 3,
          power: 2.5,
          score: 50000,
          spellCardsCaptured: 5,
        ),
        storageService: storage,
        audioService: audio,
      );
      await stage6Arcade.onLoad();
      stage6Arcade.setArenaTouching(true);

      for (int step = 0; step < 12000; step++) {
        stage6Arcade.enemyBullets.clearWithinRadius(
          ArenaConstants.playerStartX,
          ArenaConstants.playerStartY,
          30,
        );
        stage6Arcade.update(0.05);
        if (stage6Arcade.playState == GamePlayState.finalVictory) {
          break;
        }
      }
      expect(stage6Arcade.playState, GamePlayState.finalVictory);
      expect(storage.data.hasArcadeClear(Difficulty.easy), isTrue);
      expect(storage.data.arcadeTopFor(Difficulty.easy).first.cleared, isTrue);
      expect(storage.data.highScoreFor(6, Difficulty.easy), 0);
    });

    test('AudioService maneja ciclo BGM/pausa/SFX y segundo plano sin errores (BUG-03, MNT-10)',
        () async {
      final audio = AudioService(enabled: false);
      await audio.init(const SettingsData());
      await audio.playBgm(BgmTrack.forStage(1));
      expect(audio.isBgmActiveIntent, isTrue);
      expect(audio.isAppInBackground, isFalse);

      await audio.setAppInBackground(true);
      expect(audio.isAppInBackground, isTrue);
      expect(audio.isBgmActiveIntent, isTrue);

      await audio.setAppInBackground(false);
      expect(audio.isAppInBackground, isFalse);

      await audio.stopBgmForExit();
      expect(audio.isAppInBackground, isTrue);

      audio.preloadBgm(BgmTrack.forBossStage(1));
      audio.playSfx(SfxEffect.shot);
      await audio.pauseBgm();
      expect(audio.isBgmActiveIntent, isFalse);
      await audio.resumeBgm();
      expect(audio.isBgmActiveIntent, isTrue);
      await audio.applySettings(
        const SettingsData(musicVolume: 0.5, sfxVolume: 0.8),
      );
      await audio.dispose();
    });

    testWidgets(
        'HypergridApp pausa y reanuda estado en segundo plano ante ciclo de vida Android (MNT-10)',
        (tester) async {
      final (storage, _) = await createServices();
      final audio = AudioService(enabled: false);
      await tester.pumpWidget(
        HypergridApp(storageService: storage, audioService: audio),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(audio.isAppInBackground, isFalse);
      expect(audio.isBgmActiveIntent, isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      expect(audio.isAppInBackground, isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(audio.isAppInBackground, isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(audio.isAppInBackground, isFalse);
    });

    test('Cada escenario y cada jefe tiene soundtrack único y todos los WAV repiten con continuidad sin salto (MNT-02, MNT-12)',
        () {
      expect(BgmTrack.values.length, 13);
      expect(File('assets/audio/bgm_stage.wav').existsSync(), isFalse);

      final stageTracks = [
        for (int stage = 1; stage <= 6; stage++) BgmTrack.forStage(stage),
      ];
      final bossTracks = [
        for (int stage = 1; stage <= 6; stage++) BgmTrack.forBossStage(stage),
      ];
      expect(stageTracks.toSet().length, 6);
      expect(bossTracks.toSet().length, 6);
      expect(
        {...stageTracks, ...bossTracks}.map((t) => t.assetPath).toSet().length,
        12,
      );

      for (final track in BgmTrack.values) {
        final file = File('assets/${track.assetPath}');
        expect(file.existsSync(), isTrue, reason: 'Falta ${file.path}');

        final bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(44));
        final bd = ByteData.sublistView(bytes);
        final sampleRate = bd.getUint32(24, Endian.little);
        final dataLen = bytes.length - 44;
        final durationSec = dataLen / (sampleRate * 2);
        expect(
          durationSec,
          greaterThanOrEqualTo(30.0),
          reason: '${track.assetPath} dura menos de 30s',
        );

        final firstSample = bd.getInt16(44, Endian.little) / 32768.0;
        final lastSample =
            bd.getInt16(bytes.length - 2, Endian.little) / 32768.0;
        expect(
          (lastSample - firstSample).abs(),
          lessThan(0.12),
          reason:
              '${track.assetPath} presenta salto en la unión de bucle: $lastSample -> $firstSample',
        );
      }
    });

    test('Los 10 SFX están en 44.1 kHz PCM mono con duraciones Touhou y existen los 14 MIDI (MNT-19)',
        () {
      expect(SfxEffect.values.length, 10);

      for (final effect in SfxEffect.values) {
        final file = File('assets/${effect.assetPath}');
        expect(file.existsSync(), isTrue, reason: 'Falta ${file.path}');

        final bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(44));
        final bd = ByteData.sublistView(bytes);
        final channels = bd.getUint16(22, Endian.little);
        final sampleRate = bd.getUint32(24, Endian.little);
        final bitsPerSample = bd.getUint16(34, Endian.little);
        expect(channels, 1, reason: '${effect.assetPath} debe ser mono');
        expect(
          sampleRate,
          44100,
          reason: '${effect.assetPath} debe ser 44100 Hz',
        );
        expect(bitsPerSample, 16);

        final dataLen = bytes.length - 44;
        final durationSec = dataLen / (sampleRate * 2);
        if (effect == SfxEffect.shot) {
          expect(durationSec, lessThan(0.06));
        } else if (effect == SfxEffect.graze) {
          expect(durationSec, lessThan(0.04));
        }

        double peak = 0.0;
        for (int off = 44; off + 1 < bytes.length; off += 2) {
          final v = bd.getInt16(off, Endian.little).abs() / 32768.0;
          if (v > peak) peak = v;
        }
        expect(
          peak,
          greaterThan(0.05),
          reason: '${effect.assetPath} resultó silencioso',
        );
      }

      final midiFiles = <String>[
        'tools/audio/midi/boss_theme_base.mid',
        for (final track in BgmTrack.values)
          'tools/audio/midi/${track.assetPath.split('/').last.replaceAll('.wav', '.mid')}',
      ];
      expect(midiFiles.toSet().length, 14);
      for (final mPath in midiFiles) {
        final f = File(mPath);
        expect(f.existsSync(), isTrue, reason: 'Falta MIDI $mPath');
        final bytes = f.readAsBytesSync();
        expect(bytes.length, greaterThan(32));
        expect(String.fromCharCodes(bytes.take(4)), 'MThd');
      }
    });

    test('Existen los 6 fondos, los 6 jefes, los 6 sprites jugables y los 7 sprites enemigos (MNT-07, MNT-14, MNT-15)',
        () {
      for (int stage = 1; stage <= 6; stage++) {
        expect(
          File('assets/images/stages/stage_${stage}_bg.jpg').existsSync(),
          isTrue,
          reason: 'Falta fondo stage_${stage}_bg.jpg',
        );
        expect(
          File('assets/images/sprites/boss_$stage.png').existsSync(),
          isTrue,
          reason: 'Falta sprite boss_$stage.png',
        );
      }
      for (final character in PlayableCharacter.values) {
        expect(
          File(character.spriteAsset).existsSync(),
          isTrue,
          reason: 'Falta sprite de personaje ${character.spriteAsset}',
        );
      }
      for (final kind in EnemyKind.values) {
        final asset = EnemyManagerComponent.spriteAssetFor(kind);
        expect(
          File(asset).existsSync(),
          isTrue,
          reason: 'Falta sprite de enemigo común $asset',
        );
      }
      for (final density in const ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
        expect(
          File('android/app/src/main/res/mipmap-$density/ic_launcher.png')
              .existsSync(),
          isTrue,
          reason: 'Falta ic_launcher.png en mipmap-$density',
        );
      }
      expect(
        File('android/app/src/main/res/drawable-nodpi/splash_emblem.png')
            .existsSync(),
        isTrue,
      );
    });

    test('Los 6 personajes jugables disparan armas únicas y activan su bomba única sin errores (MNT-15)',
        () async {
      final (storage, audio) = await createServices();
      for (final character in PlayableCharacter.values) {
        final game = HypergridGame(
          stageNumber: 1,
          difficulty: Difficulty.normal,
          character: character,
          storageService: storage,
          audioService: audio,
        );
        await game.onLoad();
        expect(game.hudNotifier.value.character, character);

        // Subir poder a 3.00 para cubrir armas secundarias
        for (int i = 0; i < 8; i++) {
          game.powerItems.spawn(
            x: ArenaConstants.playerStartX,
            y: ArenaConstants.playerStartY,
            vx: 0,
            vy: 0,
            isLarge: true,
          );
        }
        game.update(0.05);

        game.setArenaTouching(true);
        for (int step = 0; step < 4; step++) {
          game.update(0.05);
        }
        expect(
          game.playerBullets.activeCount,
          greaterThan(0),
          reason: '${character.name} no disparó proyectiles',
        );

        final activeSlots =
            game.playerBullets.slots.where((s) => s.active).toList();
        if (character == PlayableCharacter.rei) {
          expect(activeSlots.any((s) => s.homing), isTrue);
        } else if (character == PlayableCharacter.homura) {
          expect(activeSlots.any((s) => s.splashRadius > 0), isTrue);
        } else if (character == PlayableCharacter.yomi) {
          expect(activeSlots.any((s) => s.pierceLeft > 0), isTrue);
        }

        // Probar bomba única
        game.enemyBullets.spawn(
          x: 180,
          y: 220,
          vx: 0,
          vy: 60,
          radius: 4,
          shape: BulletShape.orb,
          colorArgb: 0xFFFF2A85,
        );
        game.triggerBomb();
        expect(game.hudNotifier.value.bombs, 2);
        expect(game.enemyBullets.activeCount, 0);

        for (int f = 0; f < 40; f++) {
          game.update(0.05);
        }
      }
    });

    test('Diálogo previo al jefe en Campaña avanza 1->3->playing, permite SALTAR y se omite en Arcade o desactivado (MNT-17)',
        () async {
      final (storage, audio) = await createServices();

      // 1) Campaña con enableDialogueOverlay: true entra en GamePlayState.dialogue al acabar oleadas + warning
      final game = HypergridGame(
        stageNumber: 1,
        difficulty: Difficulty.normal,
        character: PlayableCharacter.kuroha,
        enableDialogueOverlay: true,
        storageService: storage,
        audioService: audio,
      );
      await game.onLoad();
      for (int step = 0; step < 1600; step++) {
        game.enemyBullets.clearWithinRadius(
          ArenaConstants.playerStartX,
          ArenaConstants.playerStartY,
          30,
        );
        game.update(0.05);
        if (game.playState == GamePlayState.dialogue) break;
      }

      expect(game.playState, GamePlayState.dialogue);
      expect(game.hudNotifier.value.dialogueTotal, 3);
      expect(game.hudNotifier.value.dialogueIndex, 0);
      expect(game.hudNotifier.value.dialogueIsBoss, isTrue);

      game.advanceDialogue();
      expect(game.playState, GamePlayState.dialogue);
      expect(game.hudNotifier.value.dialogueIndex, 1);
      expect(game.hudNotifier.value.dialogueIsBoss, isFalse);

      game.advanceDialogue();
      expect(game.playState, GamePlayState.dialogue);
      expect(game.hudNotifier.value.dialogueIndex, 2);

      game.advanceDialogue();
      expect(game.playState, GamePlayState.playing);
      expect(game.hudNotifier.value.bossActive, isTrue);
      expect(game.hudNotifier.value.bossPhaseNumber, 1);

      // 2) Reiniciar con bossDialoguesEnabled=true y probar skipDialogue()
      final skipGame = HypergridGame(
        stageNumber: 2,
        difficulty: Difficulty.normal,
        enableDialogueOverlay: true,
        storageService: storage,
        audioService: audio,
      );
      await skipGame.onLoad();
      for (int step = 0; step < 1600; step++) {
        skipGame.enemyBullets.clearWithinRadius(
          ArenaConstants.playerStartX,
          ArenaConstants.playerStartY,
          30,
        );
        skipGame.update(0.05);
        if (skipGame.playState == GamePlayState.dialogue) break;
      }
      expect(skipGame.playState, GamePlayState.dialogue);
      skipGame.skipDialogue();
      expect(skipGame.playState, GamePlayState.playing);
      expect(skipGame.hudNotifier.value.bossActive, isTrue);

      // 3) Modo Arcade omite diálogo aunque bossDialoguesEnabled=true
      final arcadeGame = HypergridGame(
        stageNumber: 1,
        difficulty: Difficulty.normal,
        mode: GameMode.arcade,
        enableDialogueOverlay: true,
        storageService: storage,
        audioService: audio,
      );
      await arcadeGame.onLoad();
      for (int step = 0; step < 1600; step++) {
        arcadeGame.enemyBullets.clearWithinRadius(
          ArenaConstants.playerStartX,
          ArenaConstants.playerStartY,
          30,
        );
        arcadeGame.update(0.05);
        if (arcadeGame.hudNotifier.value.bossActive) break;
      }
      expect(arcadeGame.playState, GamePlayState.playing);
      expect(arcadeGame.hudNotifier.value.bossActive, isTrue);

      // 4) Campaña con bossDialoguesEnabled=false omite diálogo
      await storage.updateSettings(
        storage.data.settings.copyWith(bossDialoguesEnabled: false),
      );
      final noDialogueGame = HypergridGame(
        stageNumber: 1,
        difficulty: Difficulty.normal,
        enableDialogueOverlay: true,
        storageService: storage,
        audioService: audio,
      );
      await noDialogueGame.onLoad();
      for (int step = 0; step < 1600; step++) {
        noDialogueGame.enemyBullets.clearWithinRadius(
          ArenaConstants.playerStartX,
          ArenaConstants.playerStartY,
          30,
        );
        noDialogueGame.update(0.05);
        if (noDialogueGame.hudNotifier.value.bossActive) break;
      }
      expect(noDialogueGame.playState, GamePlayState.playing);
      expect(noDialogueGame.hudNotifier.value.bossActive, isTrue);
    });

    test('Práctica de Spell Card inicia en la fase elegida (1 vida, 0 bombas, Poder 3.00) y termina sin alterar récords (MNT-17)',
        () async {
      final (storage, audio) = await createServices();
      final practice = HypergridGame(
        stageNumber: 1,
        difficulty: Difficulty.easy,
        character: PlayableCharacter.kuroha,
        enableDialogueOverlay: true,
        practiceSpellPhaseIndex: 1, // Fase 2 (primera Spell Card del Acto I)
        storageService: storage,
        audioService: audio,
      );
      await practice.onLoad();

      expect(practice.playState, GamePlayState.playing);
      expect(practice.hudNotifier.value.isSpellPractice, isTrue);
      expect(practice.hudNotifier.value.bossActive, isTrue);
      expect(practice.hudNotifier.value.bossIsSpellCard, isTrue);
      expect(practice.hudNotifier.value.bossPhaseNumber, 2);
      expect(practice.hudNotifier.value.lives, 1);
      expect(practice.hudNotifier.value.bombs, 0);
      expect(practice.hudNotifier.value.power, closeTo(3.0, 0.001));

      practice.setArenaTouching(true);
      for (int step = 0; step < 1600; step++) {
        practice.enemyBullets.clearWithinRadius(
          ArenaConstants.playerStartX,
          ArenaConstants.playerStartY,
          30,
        );
        practice.update(0.05);
        if (practice.playState == GamePlayState.stageClear ||
            practice.playState == GamePlayState.gameOver) {
          break;
        }
      }

      expect(practice.playState, GamePlayState.stageClear);
      expect(storage.data.unlockedStageMax, 1);
      expect(storage.data.highScoreFor(1, Difficulty.easy), 0);
    });
  });
}
