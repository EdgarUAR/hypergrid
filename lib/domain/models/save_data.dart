import 'difficulty.dart';

/// Ajustes locales del jugador (RF-20, RNF-06).
class SettingsData {
  const SettingsData({
    this.touchSensitivity = defaultSensitivity,
    this.musicVolume = defaultMusicVolume,
    this.sfxVolume = defaultSfxVolume,
    this.hapticsEnabled = true,
    this.screenShakeEnabled = true,
    this.showFpsCounter = false,
    this.bossDialoguesEnabled = true,
  });

  static const double minSensitivity = 0.60;
  static const double maxSensitivity = 1.80;
  static const double defaultSensitivity = 1.15;
  static const double defaultMusicVolume = 0.70;
  static const double defaultSfxVolume = 0.85;

  final double touchSensitivity;
  final double musicVolume;
  final double sfxVolume;
  final bool hapticsEnabled;
  final bool screenShakeEnabled;
  final bool showFpsCounter;
  final bool bossDialoguesEnabled;

  SettingsData copyWith({
    double? touchSensitivity,
    double? musicVolume,
    double? sfxVolume,
    bool? hapticsEnabled,
    bool? screenShakeEnabled,
    bool? showFpsCounter,
    bool? bossDialoguesEnabled,
  }) {
    return SettingsData(
      touchSensitivity: (touchSensitivity ?? this.touchSensitivity)
          .clamp(minSensitivity, maxSensitivity)
          .toDouble(),
      musicVolume:
          (musicVolume ?? this.musicVolume).clamp(0.0, 1.0).toDouble(),
      sfxVolume: (sfxVolume ?? this.sfxVolume).clamp(0.0, 1.0).toDouble(),
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      screenShakeEnabled: screenShakeEnabled ?? this.screenShakeEnabled,
      showFpsCounter: showFpsCounter ?? this.showFpsCounter,
      bossDialoguesEnabled: bossDialoguesEnabled ?? this.bossDialoguesEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'touchSensitivity': touchSensitivity,
        'musicVolume': musicVolume,
        'sfxVolume': sfxVolume,
        'hapticsEnabled': hapticsEnabled,
        'screenShakeEnabled': screenShakeEnabled,
        'showFpsCounter': showFpsCounter,
        'bossDialoguesEnabled': bossDialoguesEnabled,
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
    final haptics =
        raw['hapticsEnabled'] is bool ? raw['hapticsEnabled'] as bool : true;
    final shake = raw['screenShakeEnabled'] is bool
        ? raw['screenShakeEnabled'] as bool
        : true;
    final fps =
        raw['showFpsCounter'] is bool ? raw['showFpsCounter'] as bool : false;
    final dialogues = raw['bossDialoguesEnabled'] is bool
        ? raw['bossDialoguesEnabled'] as bool
        : true;
    return SettingsData(
      touchSensitivity: sens,
      musicVolume: music,
      sfxVolume: sfx,
      hapticsEnabled: haptics,
      screenShakeEnabled: shake,
      showFpsCounter: fps,
      bossDialoguesEnabled: dialogues,
    );
  }

  static double _parseDouble(Object? value, double fallback) {
    if (value is num && value.isFinite) return value.toDouble();
    return fallback;
  }
}

/// Registro individual del Top local de Modo Arcade (MNT-13, MNT-16).
class ArcadeScoreEntry {
  const ArcadeScoreEntry({
    required this.score,
    required this.stageReached,
    required this.cleared,
    required this.spellCardsCaptured,
    this.characterId = 'rei',
  });

  final int score;
  final int stageReached;
  final bool cleared;
  final int spellCardsCaptured;
  final String characterId;

  Map<String, dynamic> toJson() => {
        'score': score,
        'stageReached': stageReached,
        'cleared': cleared,
        'spellCardsCaptured': spellCardsCaptured,
        'characterId': characterId,
      };

  static ArcadeScoreEntry? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final scoreRaw = raw['score'];
    if (scoreRaw is! num || scoreRaw < 0) return null;
    final stageRaw = raw['stageReached'];
    final clearedRaw = raw['cleared'];
    final scRaw = raw['spellCardsCaptured'];
    final charRaw = raw['characterId'];
    return ArcadeScoreEntry(
      score: scoreRaw.toInt(),
      stageReached: stageRaw is num ? stageRaw.toInt().clamp(1, 6) : 1,
      cleared: clearedRaw is bool ? clearedRaw : false,
      spellCardsCaptured: scRaw is num ? scRaw.toInt().clamp(0, 18) : 0,
      characterId: charRaw is String && charRaw.isNotEmpty ? charRaw : 'rei',
    );
  }
}

/// Estado persistente local en el dispositivo (RF-19, RF-20, RN-09, D-06).
class SaveData {
  SaveData({
    this.schemaVersion = currentSchemaVersion,
    required int unlockedStageMax,
    required Map<Difficulty, Set<int>> defeatedBosses,
    required Map<String, int> highScores,
    Map<Difficulty, List<ArcadeScoreEntry>>? arcadeScores,
    this.lastCharacterId = 'rei',
    this.settings = const SettingsData(),
  })  : unlockedStageMax = unlockedStageMax.clamp(1, totalStages),
        defeatedBosses = {
          for (final d in Difficulty.values)
            d: Set<int>.unmodifiable(
              (defeatedBosses[d] ?? const <int>{})
                  .where((s) => s >= 1 && s <= totalStages),
            ),
        },
        highScores = Map<String, int>.unmodifiable(highScores),
        arcadeScores = {
          for (final d in Difficulty.values)
            d: List<ArcadeScoreEntry>.unmodifiable(
              (arcadeScores?[d] ?? const <ArcadeScoreEntry>[])
                  .take(maxArcadeEntries),
            ),
        };

  static const int currentSchemaVersion = 1;
  static const int totalStages = 6;
  static const int maxArcadeEntries = 5;

  final int schemaVersion;
  final int unlockedStageMax;
  final Map<Difficulty, Set<int>> defeatedBosses;
  final Map<String, int> highScores;
  final Map<Difficulty, List<ArcadeScoreEntry>> arcadeScores;
  final String lastCharacterId;
  final SettingsData settings;

  factory SaveData.defaults() {
    return SaveData(
      unlockedStageMax: 1,
      defeatedBosses: {
        for (final d in Difficulty.values) d: <int>{},
      },
      highScores: const {},
      arcadeScores: {
        for (final d in Difficulty.values) d: const <ArcadeScoreEntry>[],
      },
      lastCharacterId: 'rei',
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

  List<ArcadeScoreEntry> arcadeTopFor(Difficulty difficulty) =>
      arcadeScores[difficulty] ?? const <ArcadeScoreEntry>[];

  int bestArcadeScoreFor(Difficulty difficulty) {
    final list = arcadeTopFor(difficulty);
    return list.isEmpty ? 0 : list.first.score;
  }

  bool hasArcadeClear(Difficulty difficulty) =>
      arcadeTopFor(difficulty).any((e) => e.cleared);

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

  /// Registra una corrida de Modo Arcade en el Top 5 local de la dificultad [difficulty] (MNT-13, MNT-16).
  SaveData recordArcadeRun({
    required Difficulty difficulty,
    required int score,
    required int stageReached,
    required bool cleared,
    required int spellCardsCaptured,
    String characterId = 'rei',
  }) {
    if (score <= 0 && !cleared) return this;
    final entry = ArcadeScoreEntry(
      score: score,
      stageReached: stageReached.clamp(1, totalStages),
      cleared: cleared,
      spellCardsCaptured: spellCardsCaptured.clamp(0, 18),
      characterId: characterId.isNotEmpty ? characterId : 'rei',
    );
    final updatedList = List<ArcadeScoreEntry>.from(arcadeTopFor(difficulty))
      ..add(entry)
      ..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        if (byScore != 0) return byScore;
        if (a.cleared != b.cleared) return a.cleared ? -1 : 1;
        return b.stageReached.compareTo(a.stageReached);
      });
    final trimmed = updatedList.take(maxArcadeEntries).toList();
    final nextArcade = {
      for (final d in Difficulty.values)
        d: d == difficulty ? trimmed : arcadeTopFor(d),
    };
    return copyWith(arcadeScores: nextArcade);
  }

  SaveData copyWith({
    int? unlockedStageMax,
    Map<Difficulty, Set<int>>? defeatedBosses,
    Map<String, int>? highScores,
    Map<Difficulty, List<ArcadeScoreEntry>>? arcadeScores,
    String? lastCharacterId,
    SettingsData? settings,
  }) {
    return SaveData(
      schemaVersion: currentSchemaVersion,
      unlockedStageMax: unlockedStageMax ?? this.unlockedStageMax,
      defeatedBosses: defeatedBosses ?? this.defeatedBosses,
      highScores: highScores ?? this.highScores,
      arcadeScores: arcadeScores ?? this.arcadeScores,
      lastCharacterId: lastCharacterId ?? this.lastCharacterId,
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
        'arcadeScores': {
          for (final d in Difficulty.values)
            d.id: arcadeTopFor(d).map((e) => e.toJson()).toList(),
        },
        'lastCharacterId': lastCharacterId,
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

    final arcadeMap = <Difficulty, List<ArcadeScoreEntry>>{
      for (final d in Difficulty.values) d: <ArcadeScoreEntry>[],
    };
    final arcadeRaw = raw['arcadeScores'];
    if (arcadeRaw is Map<String, dynamic>) {
      for (final d in Difficulty.values) {
        final list = arcadeRaw[d.id];
        if (list is List) {
          final parsed = <ArcadeScoreEntry>[];
          for (final item in list) {
            final entry = ArcadeScoreEntry.fromJson(item);
            if (entry != null) {
              parsed.add(entry);
            }
          }
          parsed.sort((a, b) => b.score.compareTo(a.score));
          arcadeMap[d] = parsed.take(maxArcadeEntries).toList();
        }
      }
    }

    final lastCharRaw = raw['lastCharacterId'];
    final lastChar =
        lastCharRaw is String && lastCharRaw.isNotEmpty ? lastCharRaw : 'rei';

    return SaveData(
      schemaVersion: currentSchemaVersion,
      unlockedStageMax: unlocked,
      defeatedBosses: defeatedMap,
      highScores: scores,
      arcadeScores: arcadeMap,
      lastCharacterId: lastChar,
      settings: SettingsData.fromJson(raw['settings']),
    );
  }
}
