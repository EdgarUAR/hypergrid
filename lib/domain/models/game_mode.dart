import '../engine/arena_constants.dart';

/// Modos de juego disponibles en Hypergrid (MNT-13).
enum GameMode {
  campaign,
  arcade;

  bool get isArcade => this == GameMode.arcade;

  String get label => isArcade ? 'Arcade' : 'Campaña';
}

/// Estado acumulado entre actos durante una corrida continua de Modo Arcade (Opción A + Regla 2).
class ArcadeRunState {
  const ArcadeRunState({
    this.lives = ArenaConstants.initialLives,
    this.bombs = ArenaConstants.initialBombs,
    this.power = ArenaConstants.minPower,
    this.score = 0,
    this.grazeCount = 0,
    this.comboCount = 0,
    this.spellCardsCaptured = 0,
    this.nextExtendIndex = 0,
  });

  const ArcadeRunState.initial() : this();

  static const int maxLives = 5;
  static const int maxBombs = 5;
  static const List<int> extendMilestones = <int>[150000, 400000, 800000];

  final int lives;
  final int bombs;
  final double power;
  final int score;
  final int grazeCount;
  final int comboCount;
  final int spellCardsCaptured;
  final int nextExtendIndex;
}
