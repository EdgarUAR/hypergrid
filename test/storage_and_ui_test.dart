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
    testWidgets('Renderiza menú HYPERGRID y cambia dificultad actualizando capacidad D-02',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService.fromPreferences(prefs);
      final audio = AudioService(enabled: false);

      await tester.pumpWidget(
        HypergridApp(storageService: storage, audioService: audio),
      );

      expect(find.text('HYPERGRID'), findsOneWidget);
      expect(find.text('Capacidad: 500 balas'), findsOneWidget);

      await tester.tap(find.text('DIFÍCIL'));
      await tester.pumpAndSettle();
      expect(find.text('Capacidad: 800 balas'), findsOneWidget);

      await tester.tap(find.text('FÁCIL'));
      await tester.pumpAndSettle();
      expect(find.text('Capacidad: 300 balas'), findsOneWidget);

      await tester.tap(find.text('SELECCIONAR ESCENARIO'));
      await tester.pumpAndSettle();
      expect(find.text('Acceso Perimetral'), findsOneWidget);
    });
  });
}
