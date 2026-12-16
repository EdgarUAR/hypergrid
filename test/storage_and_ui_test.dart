import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hypergrid/app/hypergrid_app.dart';
import 'package:hypergrid/domain/models/difficulty.dart';
import 'package:hypergrid/domain/models/save_data.dart';
import 'package:hypergrid/game/hud_snapshot.dart';
import 'package:hypergrid/services/audio_service.dart';
import 'package:hypergrid/services/storage_service.dart';
import 'package:hypergrid/ui/formatters/score_formatter.dart';
import 'package:hypergrid/ui/overlays/game_hud_overlay.dart';
import 'package:hypergrid/ui/overlays/game_result_overlays.dart';
import 'package:hypergrid/ui/screens/high_scores_screen.dart';
import 'package:hypergrid/ui/screens/how_to_play_screen.dart';
import 'package:hypergrid/ui/screens/settings_screen.dart';
import 'package:hypergrid/ui/widgets/shrine_chrome.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CP-09: Persistencia local, récords y recuperación segura (RNF-06)', () {
    test('Guarda progreso, récords y ajustes entre instancias', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService.fromPreferences(prefs);

      expect(storage.data.unlockedStageMax, 1);
      expect(storage.data.isStageUnlocked(1), isTrue);
      expect(storage.data.isStageUnlocked(2), isFalse);

      await storage.recordStageClear(
        stageNumber: 1,
        difficulty: Difficulty.normal,
        score: 85000,
      );
      // Puntaje menor no debe sobrescribir récord (RN-09)
      await storage.recordAttemptScore(
        stageNumber: 1,
        difficulty: Difficulty.normal,
        score: 40000,
      );
      await storage.updateSettings(
        const SettingsData(
          touchSensitivity: 1.45,
          musicVolume: 0.4,
          sfxVolume: 0.9,
        ),
      );

      // Recargar simulando reinicio de la app
      final reloaded = StorageService.fromPreferences(prefs);
      expect(reloaded.data.unlockedStageMax, 2);
      expect(reloaded.data.isBossDefeated(1, Difficulty.normal), isTrue);
      expect(reloaded.data.highScoreFor(1, Difficulty.normal), 85000);

      await reloaded.recordStageClear(
        stageNumber: 1,
        difficulty: Difficulty.lunatic,
        score: 210000,
      );
      final withLunatic = StorageService.fromPreferences(prefs);
      expect(withLunatic.data.isBossDefeated(1, Difficulty.lunatic), isTrue);
      expect(withLunatic.data.highScoreFor(1, Difficulty.lunatic), 210000);
      expect(reloaded.data.settings.touchSensitivity, closeTo(1.45, 0.001));
      expect(reloaded.data.settings.musicVolume, closeTo(0.4, 0.001));
      expect(reloaded.data.settings.sfxVolume, closeTo(0.9, 0.001));
    });

    test('Se recupera con valores por defecto ante JSON corrupto (RNF-06)', () async {
      SharedPreferences.setMockInitialValues({
        StorageService.storageKey: '{json-corrupto-sin-cierre',
      });
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService.fromPreferences(prefs);

      expect(storage.data.unlockedStageMax, 1);
      expect(storage.data.highScores, isEmpty);
      expect(
        storage.data.settings.touchSensitivity,
        SettingsData.defaultSensitivity,
      );
    });

    test(
        'Top 5 de Modo Arcade guarda orden, 1CC, separa dificultades y carga JSON previo sin arcadeScores (MNT-13)',
        () async {
      // Simular JSON guardado de una versión anterior sin la clave arcadeScores
      final legacyJson = jsonEncode({
        'schemaVersion': 1,
        'unlockedStageMax': 3,
        'defeatedBosses': {
          'easy': [1],
          'normal': [1, 2],
          'hard': <int>[],
        },
        'highScores': {'stage_1_normal': 50000},
        'settings': {
          'touchSensitivity': 1.2,
          'musicVolume': 0.7,
          'sfxVolume': 0.85,
        },
      });
      SharedPreferences.setMockInitialValues({
        StorageService.storageKey: legacyJson,
      });
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService.fromPreferences(prefs);
      expect(storage.data.unlockedStageMax, 3);
      expect(storage.data.arcadeTopFor(Difficulty.normal), isEmpty);

      // Registrar 6 corridas en Lunático: solo conserva Top 5 ordenadas
      final scores = [120000, 310000, 90000, 450000, 215000, 180000];
      for (int i = 0; i < scores.length; i++) {
        await storage.recordArcadeRun(
          difficulty: Difficulty.lunatic,
          score: scores[i],
          stageReached: i == 3 ? 6 : 4,
          cleared: i == 3,
          spellCardsCaptured: i == 3 ? 14 : 6,
        );
      }

      final reloaded = StorageService.fromPreferences(prefs);
      final top = reloaded.data.arcadeTopFor(Difficulty.lunatic);
      expect(top.length, 5);
      expect(top.map((e) => e.score).toList(), [450000, 310000, 215000, 180000, 120000]);
      expect(top.first.cleared, isTrue);
      expect(top.first.characterId, 'rei');
      expect(reloaded.data.hasArcadeClear(Difficulty.lunatic), isTrue);
      expect(reloaded.data.arcadeTopFor(Difficulty.normal), isEmpty);

      // Nuevos ajustes de háptica, shake, monitor FPS, diálogos y último personaje (MNT-16, MNT-17)
      expect(reloaded.data.settings.hapticsEnabled, isTrue);
      expect(reloaded.data.settings.screenShakeEnabled, isTrue);
      expect(reloaded.data.settings.showFpsCounter, isFalse);
      expect(reloaded.data.settings.bossDialoguesEnabled, isTrue);
      expect(reloaded.data.lastCharacterId, 'rei');

      await reloaded.updateSettings(
        reloaded.data.settings.copyWith(
          hapticsEnabled: false,
          screenShakeEnabled: false,
          showFpsCounter: true,
          bossDialoguesEnabled: false,
        ),
      );
      await reloaded.updateLastCharacter('kuroha');

      final reloaded2 = StorageService.fromPreferences(prefs);
      expect(reloaded2.data.settings.hapticsEnabled, isFalse);
      expect(reloaded2.data.settings.screenShakeEnabled, isFalse);
      expect(reloaded2.data.settings.showFpsCounter, isTrue);
      expect(reloaded2.data.settings.bossDialoguesEnabled, isFalse);
      expect(reloaded2.data.lastCharacterId, 'kuroha');
    });
  });

  group('UI principal y navegación', () {
    testWidgets(
        'Renderiza menú Crimson Shrine limpio, abre dificultad tras INICIAR y navega a escenarios',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService.fromPreferences(prefs);
      final audio = AudioService(enabled: false);

      await tester.pumpWidget(
        HypergridApp(storageService: storage, audioService: audio),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('HYPERGRID'), findsOneWidget);
      expect(find.text('弾幕格子 ~ Hypergrid'), findsOneWidget);
      expect(find.text('INICIAR'), findsOneWidget);
      expect(find.text('ARCADE'), findsOneWidget);
      expect(find.text('ESCENARIOS'), findsOneWidget);
      expect(find.text('PUNTAJES'), findsOneWidget);
      expect(find.text('AJUSTES'), findsOneWidget);
      expect(find.text('SALIR'), findsOneWidget);
      expect(find.text('DIFICULTAD'), findsNothing);

      // Al tocar ARCADE abre el selector de las 4 dificultades en modo Arcade (MNT-13)
      await tester.tap(find.text('ARCADE'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('ARCADE · DIFICULTAD'), findsOneWidget);
      expect(find.text('FÁCIL'), findsOneWidget);
      expect(find.text('NORMAL'), findsOneWidget);
      expect(find.text('DIFÍCIL'), findsOneWidget);
      expect(find.text('LUNÁTICO'), findsOneWidget);

      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      // Al tocar INICIAR abre el submenú dedicado de dificultad (Opción A, MNT-09)
      await tester.tap(find.text('INICIAR'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('ELIGE TU DIFICULTAD'), findsOneWidget);
      expect(find.text('FÁCIL'), findsOneWidget);
      expect(find.text('NORMAL'), findsOneWidget);
      expect(find.text('DIFÍCIL'), findsOneWidget);
      expect(find.text('LUNÁTICO'), findsOneWidget);
      expect(find.textContaining('300 balas'), findsOneWidget);
      expect(find.textContaining('500 balas'), findsOneWidget);
      expect(find.textContaining('800 balas'), findsOneWidget);
      expect(find.textContaining('1100 balas'), findsOneWidget);

      // Botón CÓMO JUGAR en selector de dificultad abre la guía básica (MNT-16)
      await tester.scrollUntilVisible(
        find.text('CÓMO JUGAR'),
        180.0,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('CÓMO JUGAR'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.text('Guía rápida del Santuario · Controles en Android'),
        findsOneWidget,
      );
      expect(find.textContaining('Modo FOCUS'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('ENTENDIDO'),
        200.0,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.text('ENTENDIDO'));
      await tester.pump();
      await tester.tap(find.text('ENTENDIDO'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      // Al tocar INICIAR -> NORMAL abre el selector de los 6 personajes (MNT-15)
      await tester.scrollUntilVisible(
        find.text('NORMAL'),
        -180.0,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('NORMAL'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('ELIGE TU PERSONAJE'), findsOneWidget);
      expect(find.text('REI'), findsOneWidget);
      expect(find.text('KUROHA'), findsOneWidget);
      expect(find.text('SAKUYA-HIME'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('YOMI'),
        220.0,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pump();
      expect(find.text('HOMURA'), findsOneWidget);
      expect(find.text('SUIREN'), findsOneWidget);
      expect(find.text('YOMI'), findsOneWidget);

      // Regresar al menú y abrir ESCENARIOS -> Acto I -> ELIGE TU PERSONAJE (MNT-15)
      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('ESCENARIOS'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Santuario del Umbral'), findsOneWidget);
      expect(find.textContaining('KAGURA-01'), findsOneWidget);

      await tester.tap(find.text('Santuario del Umbral'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('ELIGE TU PERSONAJE'), findsOneWidget);
      expect(find.text('REI'), findsOneWidget);

      // Volver a ESCENARIOS y probar pestaña SPELL CARDS (Opción B, MNT-17)
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('ACTOS'), findsOneWidget);
      expect(find.text('SPELL CARDS'), findsOneWidget);
      await tester.tap(find.text('SPELL CARDS'));
      await tester.pump();
      expect(find.text('ACTO I · KAGURA-01 · FASE 2'), findsOneWidget);
      expect(find.textContaining('Practicar · 1 vida, 0 bombas, Poder 3.00'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('ACTO II · HOTARU-IX · FASE 2'),
        180.0,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('ACTO II · HOTARU-IX · FASE 2'), findsOneWidget);
      expect(find.text('Desbloquea el Acto II en Campaña'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text('ACTO I · KAGURA-01 · FASE 2'),
        -180.0,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('ACTO I · KAGURA-01 · FASE 2'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('ELIGE TU PERSONAJE'), findsOneWidget);
      expect(find.textContaining('Práctica Spell'), findsOneWidget);
    });

    test('formatScore muestra 0 inicial y separa miles sin relleno (MNT-12)', () {
      expect(formatScore(0), '0');
      expect(formatScore(45), '45');
      expect(formatScore(999), '999');
      expect(formatScore(1000), '1,000');
      expect(formatScore(42850), '42,850');
      expect(formatScore(1250000), '1,250,000');
    });

    testWidgets(
        'GameHudOverlay y HighScoresScreen unifican el puntaje desde 0 con comas (MNT-12)',
        (tester) async {
      HudSnapshot makeHud(int score, {bool showFps = false}) => HudSnapshot(
            stageNumber: 1,
            sectorName: 'ACTO I · TORII',
            stageTitle: 'Santuario del Umbral',
            themeColorArgb: 0xFFFF4D6D,
            difficulty: Difficulty.normal,
            score: score,
            graze: 0,
            comboCount: 0,
            comboMultiplier: 1.0,
            power: 1.0,
            lives: 3,
            bombs: 3,
            isFocused: false,
            bossActive: false,
            bossWarningActive: false,
            bossName: 'KAGURA-01',
            bossSubtitle: 'Oráculo Carmesí',
            bossPhaseNumber: 1,
            bossTotalPhases: 6,
            bossPhaseTitle: '',
            bossIsSpellCard: false,
            bossHpRatio: 1.0,
            bossTimerSec: 0,
            bossRefilling: false,
            bannerText: null,
            activeEnemyBullets: 0,
            enemyBulletCapacity: 500,
            playState: GamePlayState.playing,
            spellCardsCaptured: 0,
            isNewHighScore: false,
            waveProgress: 0.2,
            showFps: showFps,
          );

      final notifier = ValueNotifier<HudSnapshot>(makeHud(0));
      addTearDown(notifier.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GameHudOverlay(
              hudNotifier: notifier,
              onPause: () {},
            ),
          ),
        ),
      );

      expect(find.text('00,000,000', findRichText: true), findsNothing);
      expect(find.text('PUNTAJE: 0', findRichText: true), findsOneWidget);
      expect(find.textContaining('FPS ·'), findsNothing);

      notifier.value = makeHud(1250, showFps: true);
      await tester.pump();
      expect(find.text('PUNTAJE: 1,250', findRichText: true), findsOneWidget);
      expect(find.text('60 FPS · 0 balas'), findsOneWidget);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService.fromPreferences(prefs);
      await storage.recordStageClear(
        stageNumber: 1,
        difficulty: Difficulty.normal,
        score: 85000,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HighScoresScreen(storageService: storage),
        ),
      );
      await tester.pump();
      expect(find.text('85,000'), findsOneWidget);
      expect(find.text('85,000 pts'), findsOneWidget);

      // Cambiar a pestaña ARCADE y verificar Top 5 con insignia 1CC y personaje (MNT-13, MNT-16)
      await storage.recordArcadeRun(
        difficulty: Difficulty.normal,
        score: 245000,
        stageReached: 6,
        cleared: true,
        spellCardsCaptured: 11,
        characterId: 'kuroha',
      );
      await tester.tap(find.text('ARCADE'));
      await tester.pump();
      expect(find.text('MEJOR RÉCORD ARCADE'), findsOneWidget);
      expect(find.text('245,000 pts'), findsOneWidget);
      expect(find.text('LOGRADA'), findsOneWidget);
      expect(find.text('6 actos · 1CC'), findsOneWidget);
      expect(find.text('245,000'), findsOneWidget);
      expect(find.text('Kuroha · SC 11/18'), findsOneWidget);
    });

    testWidgets(
        'Todos los submenús y modales usan estética Crimson Shrine UI sin errores de layout (MNT-18)',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService.fromPreferences(prefs);
      final audio = AudioService(enabled: false);

      await tester.pumpWidget(
        MaterialApp(
          home: SettingsScreen(
            storageService: storage,
            audioService: audio,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(ShrineSubmenuScaffold), findsOneWidget);
      expect(find.byType(ShrinePanel), findsWidgets);
      expect(find.text('CONTROLES Y AUDIO'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Diálogos previos a jefes'),
        180.0,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('COMBATE Y EXPERIENCIA'), findsOneWidget);
      expect(find.text('Diálogos previos a jefes'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(home: HowToPlayScreen()),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(ShrineSubmenuScaffold), findsOneWidget);
      expect(find.byType(ShrinePanel), findsWidgets);
      expect(find.text('1 dedo'), findsOneWidget);
      expect(find.text('2.º dedo'), findsOneWidget);
      expect(find.text('2× 2.º dedo'), findsOneWidget);

      const pausedHud = HudSnapshot(
        stageNumber: 1,
        sectorName: 'ACTO I · TORII',
        stageTitle: 'Santuario del Umbral',
        themeColorArgb: 0xFFFF4D6D,
        difficulty: Difficulty.normal,
        score: 12450,
        graze: 18,
        comboCount: 3,
        comboMultiplier: 1.15,
        power: 2.0,
        lives: 3,
        bombs: 2,
        isFocused: false,
        bossActive: true,
        bossWarningActive: false,
        bossName: 'KAGURA-01',
        bossSubtitle: 'Guardiana del Torii',
        bossPhaseNumber: 2,
        bossTotalPhases: 6,
        bossPhaseTitle: 'Sello Escarlata',
        bossIsSpellCard: true,
        bossHpRatio: 0.65,
        bossTimerSec: 25.0,
        bossRefilling: false,
        bannerText: null,
        activeEnemyBullets: 24,
        enemyBulletCapacity: 500,
        playState: GamePlayState.paused,
        spellCardsCaptured: 1,
        isNewHighScore: false,
        waveProgress: 1.0,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GameModalOverlay(
              hud: pausedHud,
              settings: const SettingsData(),
              onSettingsChanged: (_) {},
              onResume: () {},
              onRestart: () {},
              onNextStage: () {},
              onExitToMenu: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(ShrinePanel), findsOneWidget);
      expect(find.byType(ShrinePortraitMedallion), findsOneWidget);
      expect(find.text('PAUSA'), findsOneWidget);
      expect(find.text('REANUDAR'), findsOneWidget);
    });
  });
}
