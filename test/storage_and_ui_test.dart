import 'package:flutter_test/flutter_test.dart';
import 'package:hypergrid/app/hypergrid_app.dart';
import 'package:hypergrid/domain/models/difficulty.dart';
import 'package:hypergrid/domain/models/save_data.dart';
import 'package:hypergrid/game/hud_snapshot.dart';
import 'package:hypergrid/services/audio_service.dart';
import 'package:hypergrid/services/storage_service.dart';
import 'package:hypergrid/ui/formatters/score_formatter.dart';
import 'package:hypergrid/ui/overlays/game_hud_overlay.dart';
import 'package:hypergrid/ui/screens/high_scores_screen.dart';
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
      expect(find.text('ESCENARIOS'), findsOneWidget);
      expect(find.text('PUNTAJES'), findsOneWidget);
      expect(find.text('AJUSTES'), findsOneWidget);
      expect(find.text('SALIR'), findsOneWidget);
      expect(find.text('DIFICULTAD'), findsNothing);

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

      // Regresar al menú y abrir ESCENARIOS
      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('ESCENARIOS'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Santuario del Umbral'), findsOneWidget);
      expect(find.textContaining('KAGURA-01'), findsOneWidget);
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
      HudSnapshot makeHud(int score) => HudSnapshot(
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

      notifier.value = makeHud(1250);
      await tester.pump();
      expect(find.text('PUNTAJE: 1,250', findRichText: true), findsOneWidget);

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
    });
  });
}
