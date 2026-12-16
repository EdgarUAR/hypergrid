/// Niveles de dificultad del juego (RF-02, RN-08, D-02, MNT-11).
enum Difficulty {
  easy(
    id: 'easy',
    label: 'Fácil',
    description: 'Menos proyectiles y velocidad reducida',
    enemyBulletPoolCapacity: 300,
    densityScale: 0.65,
    speedScale: 0.80,
    fireRateScale: 0.80,
    hpScale: 0.80,
    scoreMultiplier: 0.75,
    revengeBulletsCount: 0,
  ),
  normal(
    id: 'normal',
    label: 'Normal',
    description: 'Experiencia equilibrada estilo Touhou',
    enemyBulletPoolCapacity: 500,
    densityScale: 1.00,
    speedScale: 1.00,
    fireRateScale: 1.00,
    hpScale: 1.00,
    scoreMultiplier: 1.00,
    revengeBulletsCount: 0,
  ),
  hard(
    id: 'hard',
    label: 'Difícil',
    description: 'Patrones densos y proyectiles rápidos',
    enemyBulletPoolCapacity: 800,
    densityScale: 1.35,
    speedScale: 1.20,
    fireRateScale: 1.20,
    hpScale: 1.20,
    scoreMultiplier: 1.50,
    revengeBulletsCount: 0,
  ),
  lunatic(
    id: 'lunatic',
    label: 'Lunático',
    description: 'Cortinas extremas y balas de venganza en oleadas',
    enemyBulletPoolCapacity: 1100,
    densityScale: 1.65,
    speedScale: 1.35,
    fireRateScale: 1.38,
    hpScale: 1.35,
    scoreMultiplier: 2.20,
    revengeBulletsCount: 3,
  );

  const Difficulty({
    required this.id,
    required this.label,
    required this.description,
    required this.enemyBulletPoolCapacity,
    required this.densityScale,
    required this.speedScale,
    required this.fireRateScale,
    required this.hpScale,
    required this.scoreMultiplier,
    required this.revengeBulletsCount,
  });

  final String id;
  final String label;
  final String description;

  /// Capacidad máxima de proyectiles enemigos en pantalla (D-02 ajustado por dificultad).
  final int enemyBulletPoolCapacity;
  final double densityScale;
  final double speedScale;
  final double fireRateScale;
  final double hpScale;
  final double scoreMultiplier;

  /// Regla C (MNT-11): balas de venganza dirigidas al derrotar enemigos menores.
  final int revengeBulletsCount;

  static Difficulty fromId(String? raw) {
    for (final value in Difficulty.values) {
      if (value.id == raw) return value;
    }
    return Difficulty.normal;
  }
}
