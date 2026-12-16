/// Formas geométricas neón de proyectiles (Etapa 3, sección 1).
enum BulletShape {
  orb,
  needle,
  diamond,
  ring,
  shard,
  beamPulse,
}

/// Primitivas declarativas de emisión para el motor de patrones (D-03).
enum EmitterKind {
  ring,
  spiral,
  aimedFan,
  oscillatingFan,
  polygon,
  crossGrid,
  wallBounce,
  curlingSpiral,
  beamLine,
  satelliteSpiral,
  splitBurst,
}

/// Patrones de desplazamiento del jefe dentro de la zona superior de la arena.
enum BossMotionKind {
  hoverCenter,
  swayHorizontal,
  figureEight,
  orbitTop,
  patrolCorners,
}

/// Tipos de enemigos menores para las oleadas previas a cada jefe (RF-09).
enum EnemyKind {
  droneLinear,
  hunterV,
  fanTurret,
  ringEmitter,
  spiralDrone,
  bounceTurret,
  sniperNeedle,
}

/// Especificación declarativa de un emisor de proyectiles (D-03).
class EmitterSpec {
  const EmitterSpec({
    required this.kind,
    required this.shape,
    required this.colorArgb,
    required this.intervalSec,
    required this.count,
    required this.speed,
    this.startDelaySec = 0.4,
    this.bulletRadius = 4.2,
    this.spreadRad = 0.85,
    this.angularStepRad = 0.24,
    this.bulletAngularVel = 0.0,
    this.bulletAccel = 0.0,
    this.bounces = 0,
    this.splitAfterSec = 0.0,
    this.splitCount = 0,
    this.satelliteCount = 2,
    this.satelliteRadius = 56.0,
    this.reverseEverySec = 0.0,
    this.polygonSides = 4,
    this.aimed = false,
    this.dualSpeedRatio = 1.0,
  });

  final EmitterKind kind;
  final BulletShape shape;
  final int colorArgb;
  final double intervalSec;
  final double startDelaySec;
  final int count;
  final double speed;
  final double bulletRadius;
  final double spreadRad;
  final double angularStepRad;
  final double bulletAngularVel;
  final double bulletAccel;
  final int bounces;
  final double splitAfterSec;
  final int splitCount;
  final int satelliteCount;
  final double satelliteRadius;
  final double reverseEverySec;
  final int polygonSides;
  final bool aimed;
  final double dualSpeedRatio;
}

/// Definición de una fase de jefe (RF-10, P-03, P-04).
class BossPhaseDef {
  const BossPhaseDef({
    required this.phaseNumber,
    required this.title,
    required this.isSpellCard,
    required this.baseHp,
    required this.durationSec,
    required this.motion,
    required this.emitters,
    this.rageUnder30Percent = false,
  });

  final int phaseNumber;
  final String title;
  final bool isSpellCard;
  final double baseHp;
  final double durationSec;
  final BossMotionKind motion;
  final List<EmitterSpec> emitters;
  final bool rageUnder30Percent;
}

/// Definición completa de un jefe con sus 6 fases (RF-10, RN-07).
class BossDef {
  const BossDef({
    required this.name,
    required this.subtitle,
    required this.primaryColorArgb,
    required this.secondaryColorArgb,
    required this.geometrySides,
    required this.phases,
  });

  final String name;
  final String subtitle;
  final int primaryColorArgb;
  final int secondaryColorArgb;
  final int geometrySides;
  final List<BossPhaseDef> phases;
}

/// Evento programado de aparición de enemigos menores en una oleada (RF-09, MNT-14).
class WaveSpawnEvent {
  const WaveSpawnEvent({
    required this.triggerTimeSec,
    required this.kind,
    required this.count,
    required this.startX,
    required this.spacingX,
    required this.targetY,
    required this.baseHp,
    required this.colorArgb,
    this.isMiniBoss = false,
    this.stayDurationSec = 8.5,
  });

  final double triggerTimeSec;
  final EnemyKind kind;
  final int count;
  final double startX;
  final double spacingX;
  final double targetY;
  final double baseHp;
  final int colorArgb;
  final bool isMiniBoss;
  final double stayDurationSec;
}

/// Definición completa de uno de los 6 escenarios de Hypergrid.
class StageDef {
  const StageDef({
    required this.stageNumber,
    required this.sectorName,
    required this.title,
    required this.themeColorArgb,
    required this.waveDurationSec,
    required this.waves,
    required this.boss,
  });

  final int stageNumber;
  final String sectorName;
  final String title;
  final int themeColorArgb;
  final double waveDurationSec;
  final List<WaveSpawnEvent> waves;
  final BossDef boss;
}
