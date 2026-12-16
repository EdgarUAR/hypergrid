import '../models/difficulty.dart';

/// Sistema de puntuación, graze, combo y bonos de Spell Card (RF-15, P-03, RN-08).
class ScoreSystem {
  ScoreSystem({
    required this.difficulty,
    int initialScore = 0,
    int initialGraze = 0,
    int initialCombo = 0,
    int initialSpellCardsCaptured = 0,
  })  : score = initialScore,
        grazeCount = initialGraze,
        comboCount = initialCombo,
        comboTimer = initialCombo > 0 ? comboDecaySec : 0.0,
        spellCardsCaptured = initialSpellCardsCaptured;

  static const double comboDecaySec = 4.0;
  static const double maxComboMultiplier = 4.0;

  final Difficulty difficulty;

  int score;
  int grazeCount;
  int comboCount;
  double comboTimer;
  int spellCardsCaptured;
  int lastBonusPoints = 0;

  double get comboMultiplier {
    final raw = 1.0 + (comboCount * 0.05);
    return raw > maxComboMultiplier ? maxComboMultiplier : raw;
  }

  void tick(double dt) {
    if (comboTimer > 0) {
      comboTimer -= dt;
      if (comboTimer <= 0) {
        comboTimer = 0;
        comboCount = 0;
      }
    }
  }

  int addGraze(int count) {
    if (count <= 0) return 0;
    grazeCount += count;
    comboCount += count;
    comboTimer = comboDecaySec;
    final pts = (count * 150 * comboMultiplier * difficulty.scoreMultiplier).round();
    score += pts;
    return pts;
  }

  int addEnemyKill(int basePoints) {
    comboCount += 2;
    comboTimer = comboDecaySec;
    final pts = (basePoints * comboMultiplier * difficulty.scoreMultiplier).round();
    score += pts;
    return pts;
  }

  int addBombBulletClear(int clearedBullets) {
    if (clearedBullets <= 0) return 0;
    final pts = (clearedBullets * 250 * difficulty.scoreMultiplier).round();
    score += pts;
    return pts;
  }

  int addPhaseClear({
    required int stageNumber,
    required bool isSpellCard,
    required bool capturedCleanly,
    required bool timedOut,
  }) {
    final base = (5000 + stageNumber * 1500);
    int total = (base * difficulty.scoreMultiplier).round();

    if (isSpellCard && capturedCleanly && !timedOut) {
      spellCardsCaptured++;
      final spellBonus =
          ((18000 + stageNumber * 4500) * difficulty.scoreMultiplier).round();
      total += spellBonus;
      lastBonusPoints = spellBonus;
    } else {
      lastBonusPoints = 0;
    }

    score += total;
    return total;
  }

  /// Bono de final de acto en Modo Arcade (MNT-13).
  int addArcadeStageClearBonus({
    required int stageNumber,
    required bool noMiss,
  }) {
    final base = (12000 + stageNumber * 3000) + (noMiss ? 25000 : 0);
    final pts = (base * difficulty.scoreMultiplier).round();
    score += pts;
    return pts;
  }

  void onPlayerHit() {
    comboCount = (comboCount ~/ 2);
    comboTimer = comboCount > 0 ? comboDecaySec * 0.5 : 0;
  }

  void reset() {
    score = 0;
    grazeCount = 0;
    comboCount = 0;
    comboTimer = 0;
    spellCardsCaptured = 0;
    lastBonusPoints = 0;
  }
}
