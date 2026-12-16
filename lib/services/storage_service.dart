import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models/difficulty.dart';
import '../domain/models/save_data.dart';

/// Servicio de persistencia local JSON versionada (RF-19, RF-20, RNF-06, D-06).
class StorageService {
  StorageService._(this._prefs, SaveData initialData) : _data = initialData;

  static const String storageKey = 'hypergrid_save_v1';

  final SharedPreferences _prefs;
  SaveData _data;

  SaveData get data => _data;

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    final loaded = _loadSafely(prefs);
    return StorageService._(prefs, loaded);
  }

  /// Constructor para pruebas unitarias con instancia inyectada de SharedPreferences.
  factory StorageService.fromPreferences(SharedPreferences prefs) {
    return StorageService._(prefs, _loadSafely(prefs));
  }

  static SaveData _loadSafely(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(storageKey);
      if (raw == null || raw.trim().isEmpty) {
        return SaveData.defaults();
      }
      final decoded = jsonDecode(raw);
      return SaveData.fromJson(decoded);
    } catch (_) {
      // RNF-06: ante corrupción, inicializar valores seguros por defecto.
      return SaveData.defaults();
    }
  }

  Future<void> _persist() async {
    await _prefs.setString(storageKey, jsonEncode(_data.toJson()));
  }

  Future<SaveData> updateSettings(SettingsData nextSettings) async {
    _data = _data.copyWith(settings: nextSettings);
    await _persist();
    return _data;
  }

  Future<SaveData> recordAttemptScore({
    required int stageNumber,
    required Difficulty difficulty,
    required int score,
  }) async {
    final next = _data.recordAttemptScore(
      stageNumber: stageNumber,
      difficulty: difficulty,
      score: score,
    );
    if (!identical(next, _data)) {
      _data = next;
      await _persist();
    }
    return _data;
  }

  Future<SaveData> recordStageClear({
    required int stageNumber,
    required Difficulty difficulty,
    required int score,
  }) async {
    _data = _data.recordStageClear(
      stageNumber: stageNumber,
      difficulty: difficulty,
      score: score,
    );
    await _persist();
    return _data;
  }

  Future<SaveData> updateLastCharacter(String characterId) async {
    if (characterId.isEmpty || _data.lastCharacterId == characterId) {
      return _data;
    }
    _data = _data.copyWith(lastCharacterId: characterId);
    await _persist();
    return _data;
  }

  Future<SaveData> recordArcadeRun({
    required Difficulty difficulty,
    required int score,
    required int stageReached,
    required bool cleared,
    required int spellCardsCaptured,
    String characterId = 'rei',
  }) async {
    final next = _data.recordArcadeRun(
      difficulty: difficulty,
      score: score,
      stageReached: stageReached,
      cleared: cleared,
      spellCardsCaptured: spellCardsCaptured,
      characterId: characterId,
    );
    if (!identical(next, _data)) {
      _data = next;
      await _persist();
    }
    return _data;
  }

  Future<SaveData> resetAllProgress() async {
    _data = SaveData.defaults().copyWith(settings: _data.settings);
    await _persist();
    return _data;
  }
}
