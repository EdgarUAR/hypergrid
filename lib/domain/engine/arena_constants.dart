/// Constantes de la arena lógica y combate de Hypergrid (D-01, RN-01, RN-02, P-02).
class ArenaConstants {
  const ArenaConstants._();

  static const double width = 360.0;
  static const double height = 640.0;

  static const double playerMinX = 14.0;
  static const double playerMaxX = 346.0;
  static const double playerMinY = 28.0;
  static const double playerMaxY = 616.0;

  static const double playerStartX = 180.0;
  static const double playerStartY = 520.0;

  /// Jerarquía estricta RN-02: hitbox < visual < graze.
  static const double playerHitboxRadius = 3.2;
  static const double playerVisualRadius = 12.0;
  static const double playerGrazeRadius = 22.0;

  /// Factor de velocidad en modo focus (RN-05).
  static const double focusSpeedFactor = 0.45;

  /// Recursos iniciales y tiempos de invulnerabilidad (P-02).
  static const int initialLives = 3;
  static const int initialBombs = 3;
  static const double hitInvulnerabilitySec = 2.0;
  static const double bombInvulnerabilitySec = 1.5;
  static const double hitClearRadius = 120.0;

  static const double playerFireIntervalSec = 0.09;

  static const int playerBulletPoolCapacity = 200;
  static const int particlePoolCapacity = 150;
  static const int powerItemPoolCapacity = 64;

  /// Sistema de Poder Touhou (1.00 .. 4.00, MNT-07).
  static const double minPower = 1.00;
  static const double maxPower = 4.00;
  static const double powerDropSmall = 0.08;
  static const double powerDropLarge = 0.25;
  static const double powerLossOnHit = 0.50;
  static const double powerPickupRadius = 18.0;
  static const double powerMagnetRadius = 64.0;
  static const double powerFocusMagnetRadius = 115.0;
  static const double powerAutoCollectY = 170.0;

  static const double bulletDespawnMargin = 38.0;
  static const double bossRadius = 24.0;
  static const double enemyRadius = 13.0;
}
