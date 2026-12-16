import '../domain/models/difficulty.dart';
import '../domain/models/game_mode.dart';
import '../domain/models/playable_character.dart';

/// Estado macro de la sesión de combate.
enum GamePlayState {
  playing,
  dialogue,
  paused,
  stageClear,
  gameOver,
  finalVictory,
}

/// Instantánea inmutable que alimenta el HUD Flutter vía ValueNotifier (D-04).
class HudSnapshot {
  const HudSnapshot({
    required this.stageNumber,
    required this.sectorName,
    required this.stageTitle,
    required this.themeColorArgb,
    required this.difficulty,
    required this.score,
    required this.graze,
    required this.comboCount,
    required this.comboMultiplier,
    required this.power,
    required this.lives,
    required this.bombs,
    required this.isFocused,
    required this.bossActive,
    required this.bossWarningActive,
    required this.bossName,
    required this.bossSubtitle,
    required this.bossPhaseNumber,
    required this.bossTotalPhases,
    required this.bossPhaseTitle,
    required this.bossIsSpellCard,
    required this.bossHpRatio,
    required this.bossTimerSec,
    required this.bossRefilling,
    required this.bannerText,
    required this.activeEnemyBullets,
    required this.enemyBulletCapacity,
    required this.playState,
    required this.spellCardsCaptured,
    required this.isNewHighScore,
    required this.waveProgress,
    this.mode = GameMode.campaign,
    this.character = PlayableCharacter.rei,
    this.spellCutInProgress = 0.0,
    this.spellCutInTitle = '',
    this.fps = 60.0,
    this.showFps = false,
    this.isSpellPractice = false,
    this.dialogueSpeaker = '',
    this.dialogueText = '',
    this.dialogueIsBoss = false,
    this.dialogueIndex = 0,
    this.dialogueTotal = 0,
  });

  final int stageNumber;
  final String sectorName;
  final String stageTitle;
  final int themeColorArgb;
  final Difficulty difficulty;
  final int score;
  final int graze;
  final int comboCount;
  final double comboMultiplier;
  final double power;
  final int lives;
  final int bombs;
  final bool isFocused;
  final bool bossActive;
  final bool bossWarningActive;
  final String bossName;
  final String bossSubtitle;
  final int bossPhaseNumber;
  final int bossTotalPhases;
  final String bossPhaseTitle;
  final bool bossIsSpellCard;
  final double bossHpRatio;
  final double bossTimerSec;
  final bool bossRefilling;
  final String? bannerText;
  final int activeEnemyBullets;
  final int enemyBulletCapacity;
  final GamePlayState playState;
  final int spellCardsCaptured;
  final bool isNewHighScore;
  final double waveProgress;
  final GameMode mode;
  final PlayableCharacter character;
  final double spellCutInProgress;
  final String spellCutInTitle;
  final double fps;
  final bool showFps;
  final bool isSpellPractice;
  final String dialogueSpeaker;
  final String dialogueText;
  final bool dialogueIsBoss;
  final int dialogueIndex;
  final int dialogueTotal;

  bool get isArcade => mode.isArcade;
}
