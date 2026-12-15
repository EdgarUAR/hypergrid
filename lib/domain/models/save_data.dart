import 'difficulty.dart';

/// Ajustes locales del jugador (RF-20, RNF-06).
class SettingsData {
  const SettingsData({
    this.touchSensitivity = defaultSensitivity,
    this.musicVolume = defaultMusicVolume,
    this.sfxVolume = defaultSfxVolume,
  });

  static const double minSensitivity = 0.60;
  static const double maxSensitivity = 1.80;
  static const double defaultSensitivity = 1.15;
  static const double defaultMusicVolume = 0.70;
  static const double defaultSfxVolume = 0.85;

  final double touchSensitivity;
  final double musicVolume;
  final double sfxVolume;

  SettingsData copyWith({
    double? touchSensitivity,
    double? musicVolume,
    double? sfxVolume,
  }) {
    return SettingsData(
      touchSensitivity: (touchSensitivity ?? this.touchSensitivity)
          .clamp(minSensitivity, maxSensitivity)
          .toDouble(),
      musicVolume:
          (musicVolume ?? this.musicVolume).clamp(0.0, 1.0).toDouble(),
      sfxVolume: (sfxVolume ?? this.sfxVolume).clamp(0.0, 1.0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'touchSensitivity': touchSensitivity,
        'musicVolume': musicVolume,
        'sfxVolume': sfxVolume,
      };

  factory SettingsData.fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) {
      return const SettingsData();
    }
    final sens = _parseDouble(raw['touchSensitivity'], defaultSensitivity)
        .clamp(minSensitivity, maxSensitivity)
        .toDouble();
    final music = _parseDouble(raw['musicVolume'], defaultMusicVolume)
        .clamp(0.0, 1.0)
        .toDouble();
    final sfx = _parseDouble(raw['sfxVolume'], defaultSfxVolume)
        .clamp(0.0, 1.0)
        .toDouble();
    return SettingsData(
      touchSensitivity: sens,
      musicVolume: music,
      sfxVolume: sfx,
    );
  }

  static double _parseDouble(Object? value, double fallback) {
    if (value is num && value.isFinite) return value.toDouble();
    return fallback;
  }
}

/// Estado persistente local en el dispositivo (RF-19, RF-20, RN-09, D-06).
class SaveData {
  SaveData({
    this.schemaVersion = currentSchemaVersion,
    required int unlockedStageMax,
    required Map<Difficulty, Set<int>> defeatedBosses,
    required Map<String, int> highScores,
    this.settings = const SettingsData(),
  })  : unlockedStageMax = unlockedStageMax.clamp(1, totalStages),
        defeatedBosses = {
          for (final d in Difficulty.values)
            d: Set<int>.unmodifiable(
              (defeatedBosses[d] ?? const <int>{})
                  .where((s) => s >= 1 && s <= totalStages),
            ),
        },
        highScores = Map<String, int>.unmodifiable(highScores);

  static const int currentSchemaVersion = 1;
  static const int totalStages = 6;

  final int schemaVersion;
  final int unlockedStageMax;
  final Map<Difficulty, Set<int>> defeatedBosses;
  final Map<String, int> highScores;
  final SettingsData settings;

  factory SaveData.defaults() {
    return SaveData(
      unlockedStageMax: 1,
      defeatedBosses: {
        for (final d in Difficulty.values) d: <int>{},
      },
      highScores: const {},
      settings: const SettingsData(),
    );
  }

  static String scoreKey(int stageNumber, Difficulty difficulty) =>
      'stage_${stageNumber}_${difficulty.id}';

  bool isStageUnlocked(int stageNumber) =>
      stageNumber >= 1 && stageNumber <= unlockedStageMax;

  bool isBossDefeated(int stageNumber, Difficulty difficulty) =>
      defeatedBosses[difficulty]?.contains(stageNumber) ?? false;

  bool isBossDefeatedAnyDifficulty(int stageNumber) =>
      Difficulty.values.any((d) => isBossDefeated(stageNumber, d));

  int highScoreFor(int stageNumber, Difficulty difficulty) =>
      highScores[scoreKey(stageNumber, difficulty)] ?? 0;

  /// Actualiza puntaje únicamente si supera el récord previo (RN-09).
  SaveData recordAttemptScore({
    required int stageNumber,
    required Difficulty difficulty,
    required int score,
  }) {
    if (stageNumber < 1 || stageNumber > totalStages || score <= 0) {
      return this;
    }
    final key = scoreKey(stageNumber, difficulty);
    final current = highScores[key] ?? 0;
    if (score <= current) return this;
    final nextScores = Map<String, int>.from(highScores);
    nextScores[key] = score;
    return copyWith(highScores: nextScores);
  }

  /// Registra la victoria de un escenario: desbloquea siguiente (P-01),
  /// marca jefe derrotado y actualiza récord si aplica (RN-09).
  SaveData recordStageClear({
    required int stageNumber,
    required Difficulty difficulty,
    required int score,
  }) {
    if (stageNumber < 1 || stageNumber > totalStages) return this;
    final updatedScore = recordAttemptScore(
      stageNumber: stageNumber,
      difficulty: difficulty,
      score: score,
    );
    final nextDefeated = {
      for (final d in Difficulty.values) d: Set<int>.from(defeatedBosses[d]!),
    };
    nextDefeated[difficulty]!.add(stageNumber);

    final nextUnlocked = (stageNumber + 1 > unlockedStageMax)
        ? (stageNumber + 1).clamp(1, totalStages)
        : unlockedStageMax;

    return updatedScore.copyWith(
      unlockedStageMax: nextUnlocked,
      defeatedBosses: nextDefeated,
    );
  }

  SaveData copyWith({
    int? unlockedStageMax,
    Map<Difficulty, Set<int>>? defeatedBosses,
    Map<String, int>? highScores,
    SettingsData? settings,
  }) {
    return SaveData(
      schemaVersion: currentSchemaVersion,
      unlockedStageMax: unlockedStageMax ?? this.unlockedStageMax,
      defeatedBosses: defeatedBosses ?? this.defeatedBosses,
      highScores: highScores ?? this.highScores,
      settings: settings ?? this.settings,
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'unlockedStageMax': unlockedStageMax,
        'defeatedBosses': {
          for (final d in Difficulty.values)
            d.id: (defeatedBosses[d]!.toList()..sort()),
        },
        'highScores': highScores,
        'settings': settings.toJson(),
      };

  factory SaveData.fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) {
      return SaveData.defaults();
    }
    final unlockedRaw = raw['unlockedStageMax'];
    final unlocked =
        unlockedRaw is num ? unlockedRaw.toInt().clamp(1, totalStages) : 1;

    final defeatedMap = <Difficulty, Set<int>>{
      for (final d in Difficulty.values) d: <int>{},
    };
    final defeatedRaw = raw['defeatedBosses'];
    if (defeatedRaw is Map<String, dynamic>) {
      for (final d in Difficulty.values) {
        final list = defeatedRaw[d.id];
        if (list is List) {
          for (final item in list) {
            if (item is num) {
              final s = item.toInt();
              if (s >= 1 && s <= totalStages) {
                defeatedMap[d]!.add(s);
              }
            }
          }
        }
      }
    }

    final scores = <String, int>{};
    final scoresRaw = raw['highScores'];
    if (scoresRaw is Map<String, dynamic>) {
      for (final entry in scoresRaw.entries) {
        final val = entry.value;
        if (val is num && val >= 0) {
          scores[entry.key] = val.toInt();
        }
      }
    }

    return SaveData(
      schemaVersion: currentSchemaVersion,
      unlockedStageMax: unlocked,
      defeatedBosses: defeatedMap,
      highScores: scores,
      settings: SettingsData.fromJson(raw['settings']),
    );
  }
}
