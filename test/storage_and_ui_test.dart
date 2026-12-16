import 'package:flutter_test/flutter_test.dart';
import 'package:hypergrid/app/hypergrid_app.dart';
import 'package:hypergrid/domain/models/difficulty.dart';
import 'package:hypergrid/domain/models/save_data.dart';
import 'package:hypergrid/services/audio_service.dart';
import 'package:hypergrid/services/storage_service.dart';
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
  });
}
