import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../domain/content/stages_catalog.dart';
import '../domain/engine/arena_constants.dart';
import '../domain/engine/bullet_pool.dart';
import '../domain/engine/collision_system.dart';
import '../domain/engine/pattern_runner.dart';
import '../domain/engine/score_system.dart';
import '../domain/models/difficulty.dart';
import '../domain/models/save_data.dart';
import '../domain/models/stage_models.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';
import 'components/boss_component.dart';
import 'components/bullet_renderer_component.dart';
import 'components/enemy_manager.dart';
import 'components/grid_background_component.dart';
import 'components/particle_pool_component.dart';
import 'components/player_component.dart';
import 'hud_snapshot.dart';

/// Motor principal Flame de Hypergrid (D-01..D-04).
class HypergridGame extends FlameGame {
  HypergridGame({
    required this.stageNumber,
    required this.difficulty,
    required this.storageService,
    required this.audioService,
  })  : stage = StagesCatalog.byNumber(stageNumber),
        enemyBullets = BulletPool(
          capacity: difficulty.enemyBulletPoolCapacity,
        ),
        playerBullets = BulletPool(
          capacity: ArenaConstants.playerBulletPoolCapacity,
        ),
        scoreSystem = ScoreSystem(difficulty: difficulty),
        hudNotifier = ValueNotifier<HudSnapshot>(
          _initialHud(
            StagesCatalog.byNumber(stageNumber),
            difficulty,
          ),
        ),
        super(
          camera: CameraComponent.withFixedResolution(
            width: ArenaConstants.width,
            height: ArenaConstants.height,
          ),
        );

  final int stageNumber;
  final Difficulty difficulty;
  final StorageService storageService;
  final AudioService audioService;

  final StageDef stage;
  final BulletPool enemyBullets;
  final BulletPool playerBullets;
  final ScoreSystem scoreSystem;
  final ValueNotifier<HudSnapshot> hudNotifier;

  late final GridBackgroundComponent _background;
  late final ParticlePoolComponent _particles;
  late final EnemyManagerComponent _enemyManager;
  late final BossComponent _bossComponent;
  late final BulletRendererComponent _bulletRenderer;
  late final PlayerComponent _player;

  // Estado de combate
  GamePlayState _playState = GamePlayState.playing;
  int _lives = ArenaConstants.initialLives;
  int _bombs = ArenaConstants.initialBombs;
  bool _isTouchingArena = false;
  double _fireCooldown = 0.0;
  double _bombActiveTimer = 0.0;
  double _bombDamageTick = 0.0;

  // Estado de jefe y fases (1..6)
  static const double bossPhaseRefillDurationSec = 0.90;
  bool _bossWarningActive = false;
  double _bossWarningTimer = 0.0;
  bool _bossActive = false;
  bool _bossRefilling = false;
  double _bossRefillTimer = 0.0;
  int _bossPhaseIndex = 0; // 0..5 -> fase 1..6
  double _bossPhaseHp = 1.0;
  double _bossPhaseMaxHp = 1.0;
  double _bossPhaseTimer = 0.0;
  double _bossPhaseElapsed = 0.0;
  bool _phaseCleanCapture = true;
  PatternRunner? _patternRunner;

  // Banner, cuenta regresiva y throttling de HUD
  String? _bannerText;
  double _bannerTimer = 0.0;
  double _hudSyncAccum = 0.0;
  int _resumeCountdown = 0;
  bool _isNewHighScore = false;

  GamePlayState get playState => _playState;
  SettingsData get settings => storageService.data.settings;

  static HudSnapshot _initialHud(StageDef stage, Difficulty difficulty) {
    return HudSnapshot(
      stageNumber: stage.stageNumber,
      sectorName: stage.sectorName,
      stageTitle: stage.title,
      themeColorArgb: stage.themeColorArgb,
      difficulty: difficulty,
      score: 0,
      graze: 0,
      comboCount: 0,
      comboMultiplier: 1.0,
      lives: ArenaConstants.initialLives,
      bombs: ArenaConstants.initialBombs,
      isFocused: false,
      bossActive: false,
      bossWarningActive: false,
      bossName: stage.boss.name,
      bossSubtitle: stage.boss.subtitle,
      bossPhaseNumber: 1,
      bossTotalPhases: stage.boss.phases.length,
      bossPhaseTitle: stage.boss.phases.first.title,
      bossIsSpellCard: stage.boss.phases.first.isSpellCard,
      bossHpRatio: 1.0,
      bossTimerSec: stage.boss.phases.first.durationSec,
      bossRefilling: false,
      resumeCountdown: 0,
      bannerText: '${stage.sectorName} // ${stage.title}',
      activeEnemyBullets: 0,
      enemyBulletCapacity: difficulty.enemyBulletPoolCapacity,
      playState: GamePlayState.playing,
      spellCardsCaptured: 0,
      isNewHighScore: false,
      waveProgress: 0.0,
    );
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    camera.viewfinder.anchor = Anchor.topLeft;

    _background = GridBackgroundComponent(themeColorArgb: stage.themeColorArgb);
    _particles = ParticlePoolComponent();
    _player = PlayerComponent();
    _bossComponent = BossComponent(boss: stage.boss);
    _enemyManager = EnemyManagerComponent(
      stage: stage,
      difficulty: difficulty,
      enemyBullets: enemyBullets,
      playerBullets: playerBullets,
      onEnemyKilled: (x, y, colorArgb, basePts) {
        scoreSystem.addEnemyKill(basePts);
        _particles.burst(x, y, colorArgb, count: 14, speed: 145);
        audioService.playSfx(SfxEffect.phaseClear);
      },
      onEnemyHit: () => audioService.playSfx(SfxEffect.hit),
    );
    _bulletRenderer = BulletRendererComponent(
      playerBullets: playerBullets,
      enemyBullets: enemyBullets,
    );

    world.addAll([
      _background,
      _particles,
      _enemyManager,
      _bossComponent,
      _bulletRenderer,
      _player,
    ]);

    _showBanner('${stage.sectorName} // ${stage.title}', duration: 2.6);
    audioService.playBgm(BgmTrack.stage);
    audioService.preloadBgm(BgmTrack.forBossStage(stageNumber));
    _pushHud(force: true);
  }

  /// Actualiza estado táctil del área de juego para disparo automático (RF-06).
  void setArenaTouching(bool touching) {
    _isTouchingArena = touching;
  }

  /// Arrastre relativo desde pantalla Android (RF-05, RN-01, RN-05).
  void applyRelativeScreenDrag(double dxLogical, double dyLogical) {
    if (_playState != GamePlayState.playing) return;
    final next = CollisionSystem.applyRelativeDrag(
      currentX: _player.x,
      currentY: _player.y,
      deltaX: dxLogical,
      deltaY: dyLogical,
      sensitivity: settings.touchSensitivity,
      isFocused: _player.isFocused,
    );
    _player.x = next.x;
    _player.y = next.y;
  }

  /// Botón dedicado de modo focus tipo interruptor (RF-07, RN-05).
  void toggleFocus() {
    if (_playState != GamePlayState.playing) return;
    _player.isFocused = !_player.isFocused;
    _pushHud(force: true);
  }

  /// Botón dedicado de bomba con multitouch (RF-08, RF-14, RN-06).
  void triggerBomb() {
    if (_playState != GamePlayState.playing) return;
    if (_bombs <= 0 || _bombActiveTimer > 0) return;

    _bombs--;
    _bombActiveTimer = ArenaConstants.bombInvulnerabilitySec;
    _bombDamageTick = 0.0;
    _player.invulnerableTimer = math.max(
      _player.invulnerableTimer,
      ArenaConstants.bombInvulnerabilitySec,
    );
    _phaseCleanCapture = false; // RN-06: anula bono de captura limpia

    final cleared = enemyBullets.clearAll();
    scoreSystem.addBombBulletClear(cleared);
    _enemyManager.applyBombDamage(420.0);

    _particles.spawnShockwave(
      _player.x,
      _player.y,
      stage.themeColorArgb,
      maxRadius: 430,
      speed: 560,
    );
    _particles.burst(_player.x, _player.y, 0xFFFFFFFF, count: 24, speed: 210);
    _showBanner('GRID PURGE // +$cleared PROYECTILES', duration: 1.5);
    audioService.playSfx(SfxEffect.bomb);
    _pushHud(force: true);
  }

  void pauseGame() {
    if (_playState != GamePlayState.playing &&
        _playState != GamePlayState.resuming) {
      return;
    }
    _playState = GamePlayState.paused;
    _resumeCountdown = 0;
    _isTouchingArena = false;
    pauseEngine();
    audioService.pauseBgm();
    _pushHud(force: true);
  }

  /// Inicia la cuenta regresiva visual antes de soltar de nuevo la simulación (MNT-03).
  void beginResumeCountdown(int count) {
    if (_playState != GamePlayState.paused) return;
    _playState = GamePlayState.resuming;
    _resumeCountdown = count;
    _pushHud(force: true);
  }

  void updateResumeCountdown(int count) {
    if (_playState != GamePlayState.resuming) return;
    _resumeCountdown = count;
    _pushHud(force: true);
  }

  void finishResumeCountdown() {
    if (_playState != GamePlayState.resuming) return;
    _playState = GamePlayState.playing;
    _resumeCountdown = 0;
    resumeEngine();
    audioService.resumeBgm();
    _pushHud(force: true);
  }

  void resumeGame() {
    if (_playState != GamePlayState.paused &&
        _playState != GamePlayState.resuming) {
      return;
    }
    _playState = GamePlayState.playing;
    _resumeCountdown = 0;
    resumeEngine();
    audioService.resumeBgm();
    _pushHud(force: true);
  }

  void restartStage() {
    enemyBullets.clearAll();
    playerBullets.clearAll();
    _particles.clear();
    _enemyManager.reset();
    _player.reset();
    scoreSystem.reset();

    _lives = ArenaConstants.initialLives;
    _bombs = ArenaConstants.initialBombs;
    _isTouchingArena = false;
    _fireCooldown = 0.0;
    _bombActiveTimer = 0.0;
    _bossWarningActive = false;
    _bossWarningTimer = 0.0;
    _bossActive = false;
    _bossRefilling = false;
    _bossRefillTimer = 0.0;
    _resumeCountdown = 0;
    _bossComponent.visible = false;
    _bossComponent.isSpellCard = false;
    _background.spellCardActive = false;
    _bossPhaseIndex = 0;
    _patternRunner = null;
    _isNewHighScore = false;
    _playState = GamePlayState.playing;

    resumeEngine();
    _showBanner('${stage.sectorName} // ${stage.title}', duration: 2.4);
    audioService.playBgm(BgmTrack.stage);
    _pushHud(force: true);
  }

  @override
  void update(double dt) {
    final clampedDt = dt.clamp(0.0, 0.05).toDouble();
    super.update(clampedDt);

    if (_playState != GamePlayState.playing) return;

    scoreSystem.tick(clampedDt);

    if (_bannerTimer > 0) {
      _bannerTimer -= clampedDt;
      if (_bannerTimer <= 0) {
        _bannerText = null;
      }
    }

    // Disparo automático del jugador mientras mantiene contacto (RF-06)
    _fireCooldown -= clampedDt;
    if (_isTouchingArena && _fireCooldown <= 0) {
      _fireCooldown = ArenaConstants.playerFireIntervalSec;
      _firePlayerWeapons();
    }

    // Daño sostenido y limpieza continua durante bomba activa (RF-14)
    if (_bombActiveTimer > 0) {
      _bombActiveTimer -= clampedDt;
      _bombDamageTick -= clampedDt;
      final extraCleared = enemyBullets.clearAll();
      if (extraCleared > 0) {
        scoreSystem.addBombBulletClear(extraCleared);
      }
      if (_bombDamageTick <= 0) {
        _bombDamageTick = 0.18;
        _enemyManager.applyBombDamage(140.0);
        if (_bossActive) {
          _damageBoss(165.0);
        }
      }
    }

    // Actualizar pools
    playerBullets.update(clampedDt);
    enemyBullets.update(clampedDt);

    // Sincronizar posición del jugador al gestor de oleadas
    _enemyManager.playerX = _player.x;
    _enemyManager.playerY = _player.y;

    // Transición Oleadas -> Alerta de Jefe -> Jefe
    if (!_bossActive && !_bossWarningActive && _enemyManager.wavesFinished) {
      _bossWarningActive = true;
      _bossWarningTimer = 2.2;
      _showBanner('WARNING // ${stage.boss.name}', duration: 2.2);
      audioService.playSfx(SfxEffect.spell);
      audioService.playBgm(BgmTrack.forBossStage(stageNumber));
      _pushHud(force: true);
    } else if (_bossWarningActive) {
      _bossWarningTimer -= clampedDt;
      if (_bossWarningTimer <= 0) {
        _bossWarningActive = false;
        _startBossEncounter();
      }
    } else if (_bossActive) {
      _updateBoss(clampedDt);
    }

    // Colisiones jugador vs proyectiles enemigos (hitbox + graze, RN-02..RN-04)
    final col = CollisionSystem.evaluatePlayerBullets(
      playerX: _player.x,
      playerY: _player.y,
      invulnerable: _player.isInvulnerable,
      enemyBullets: enemyBullets,
    );
    if (col.newGrazes > 0) {
      scoreSystem.addGraze(col.newGrazes);
      _particles.grazeSpark(_player.x, _player.y);
      audioService.playSfx(SfxEffect.graze);
    }
    if (col.hit) {
      _handlePlayerHit();
    }

    _hudSyncAccum += clampedDt;
    if (_hudSyncAccum >= 0.08) {
      _hudSyncAccum = 0.0;
      _pushHud();
    }
  }

  void _firePlayerWeapons() {
    audioService.playSfx(SfxEffect.shot);
    if (_player.isFocused) {
      // Modo focus: haz concentrado frontal (mayor DPS sobre el jefe)
      for (final ox in [-6.0, 0.0, 6.0]) {
        playerBullets.spawn(
          x: _player.x + ox,
          y: _player.y - 14,
          vx: 0,
          vy: -610,
          radius: 4.0,
          shape: BulletShape.needle,
          colorArgb: 0xFF00F0FF,
          damage: 10.5,
        );
      }
    } else {
      // Modo normal: abanico de 3 haces para oleadas
      for (final angle in [-math.pi / 2 - 0.14, -math.pi / 2, -math.pi / 2 + 0.14]) {
        playerBullets.spawn(
          x: _player.x,
          y: _player.y - 12,
          vx: math.cos(angle) * 580,
          vy: math.sin(angle) * 580,
          radius: 4.0,
          shape: BulletShape.needle,
          colorArgb: 0xFF00F0FF,
          damage: 10.0,
        );
      }
    }
  }

  void _startBossEncounter() {
    _bossActive = true;
    _bossComponent.visible = true;
    _bossComponent.x = ArenaConstants.width * 0.5;
    _bossComponent.y = -30.0;
    _startBossPhase(0);
  }

  void _startBossPhase(
    int phaseIndex, {
    bool withRefill = false,
    int capturedBonus = 0,
  }) {
    _bossPhaseIndex = phaseIndex;
    final phase = stage.boss.phases[phaseIndex];
    _bossPhaseMaxHp = phase.baseHp * difficulty.hpScale;
    _bossPhaseHp = _bossPhaseMaxHp;
    _bossPhaseTimer = phase.durationSec;
    _bossPhaseElapsed = 0.0;
    _phaseCleanCapture = true;
    _bossRefilling = withRefill;
    _bossRefillTimer = withRefill ? bossPhaseRefillDurationSec : 0.0;

    _bossComponent.isSpellCard = phase.isSpellCard;
    _bossComponent.hpRatio = withRefill ? 0.0 : 1.0;
    _background.spellCardActive = phase.isSpellCard;

    _patternRunner = PatternRunner(
      difficulty: difficulty,
      emitters: phase.emitters,
    );

    if (phase.isSpellCard) {
      _showBanner('SPELL CARD // ${phase.title}', duration: 2.5);
      _particles.spawnShockwave(
        _bossComponent.x,
        _bossComponent.y,
        stage.boss.primaryColorArgb,
        maxRadius: 240,
        speed: 420,
      );
      audioService.playSfx(SfxEffect.spell);
    } else if (phaseIndex == 0) {
      _showBanner('${stage.boss.name} // ${phase.title}', duration: 1.8);
    } else if (capturedBonus > 0) {
      _showBanner(
        'SPELL CAPTURADA +$capturedBonus // ${phase.title}',
        duration: 2.4,
      );
    } else {
      _showBanner('NUEVA FASE // ${phase.title}', duration: 2.0);
    }

    _pushHud(force: true);
  }

  void _updateBoss(double dt) {
    final phase = stage.boss.phases[_bossPhaseIndex];
    _bossPhaseElapsed += dt;

    // Movimiento suave hacia objetivo de fase
    final target = PatternRunner.computeBossTargetPosition(
      phase.motion,
      _bossPhaseElapsed,
    );
    _bossComponent.x += (target.x - _bossComponent.x) * math.min(1.0, dt * 3.8);
    _bossComponent.y += (target.y - _bossComponent.y) * math.min(1.0, dt * 3.8);

    // Transición animada de rellenado de barra 0 % -> 100 % al cambiar de fase (Opción 2)
    if (_bossRefilling) {
      _bossRefillTimer = math.max(0.0, _bossRefillTimer - dt);
      final refillRatio =
          (1.0 - _bossRefillTimer / bossPhaseRefillDurationSec).clamp(0.0, 1.0);
      _bossComponent.hpRatio = refillRatio;
      if (_bossRefillTimer <= 0.0) {
        _bossRefilling = false;
        _bossComponent.hpRatio = 1.0;
      }
      _pushHud(force: true);
      return;
    }

    _bossPhaseTimer = math.max(0.0, _bossPhaseTimer - dt);

    // Emisión de patrones (intensidad extra bajo 30% en Apoteosis Hypergrid)
    final hpRatio = (_bossPhaseHp / _bossPhaseMaxHp).clamp(0.0, 1.0);
    final intensity =
        (phase.rageUnder30Percent && hpRatio <= 0.30) ? 1.22 : 1.0;

    _patternRunner?.update(
      dt: dt,
      originX: _bossComponent.x,
      originY: _bossComponent.y,
      playerX: _player.x,
      playerY: _player.y,
      pool: enemyBullets,
      intensityMultiplier: intensity,
    );

    // Impacto de disparos del jugador contra el jefe
    final dmg = CollisionSystem.evaluatePlayerShotsAgainstTarget(
      targetX: _bossComponent.x,
      targetY: _bossComponent.y,
      targetRadius: ArenaConstants.bossRadius,
      playerBullets: playerBullets,
    );
    if (dmg > 0) {
      _damageBoss(dmg);
    }

    // Fin de fase por agotamiento de temporizador (P-04)
    if (_bossActive && _bossPhaseTimer <= 0) {
      _advanceBossPhase(timedOut: true);
    }
  }

  void _damageBoss(double damage) {
    if (!_bossActive || _bossRefilling) return;
    _bossPhaseHp -= damage;
    _bossComponent.hitFlash = 0.06;
    _bossComponent.hpRatio = (_bossPhaseHp / _bossPhaseMaxHp).clamp(0.0, 1.0);
    audioService.playSfx(SfxEffect.hit);

    if (_bossPhaseHp <= 0) {
      _advanceBossPhase(timedOut: false);
    }
  }

  void _advanceBossPhase({required bool timedOut}) {
    final phase = stage.boss.phases[_bossPhaseIndex];
    final clearedBullets = enemyBullets.clearAll();
    scoreSystem.addBombBulletClear(clearedBullets);

    scoreSystem.addPhaseClear(
      stageNumber: stageNumber,
      isSpellCard: phase.isSpellCard,
      capturedCleanly: _phaseCleanCapture,
      timedOut: timedOut,
    );

    _particles.burst(
      _bossComponent.x,
      _bossComponent.y,
      stage.boss.primaryColorArgb,
      count: 26,
      speed: 195,
    );
    _particles.spawnShockwave(
      _bossComponent.x,
      _bossComponent.y,
      stage.boss.secondaryColorArgb,
      maxRadius: 260,
      speed: 440,
    );

    // RN-07: secuencia estricta 1 -> 2 -> 3 -> 4 -> 5 -> 6 (con rellenado animado Opción 2)
    if (_bossPhaseIndex + 1 < stage.boss.phases.length) {
      audioService.playSfx(SfxEffect.phaseClear);
      _startBossPhase(
        _bossPhaseIndex + 1,
        withRefill: true,
        capturedBonus: scoreSystem.lastBonusPoints,
      );
    } else {
      _completeStage();
    }
  }

  void _handlePlayerHit() {
    _lives--;
    _phaseCleanCapture = false;
    scoreSystem.onPlayerHit();
    _particles.burst(_player.x, _player.y, 0xFFFF2A55, count: 28, speed: 200);
    _particles.spawnShockwave(
      _player.x,
      _player.y,
      0xFFFF2A55,
      maxRadius: ArenaConstants.hitClearRadius * 1.4,
      speed: 420,
    );
    audioService.playSfx(SfxEffect.playerHit);

    if (_lives <= 0) {
      _triggerGameOver();
      return;
    }

    // P-02: limpiar proyectiles cercanos, 2.0 s invulnerabilidad y bombas >= 3
    enemyBullets.clearWithinRadius(
      _player.x,
      _player.y,
      ArenaConstants.hitClearRadius,
    );
    _player.invulnerableTimer = ArenaConstants.hitInvulnerabilitySec;
    if (_bombs < ArenaConstants.initialBombs) {
      _bombs = ArenaConstants.initialBombs;
    }
    _pushHud(force: true);
  }

  void _completeStage() {
    _bossActive = false;
    _bossComponent.visible = false;
    _background.spellCardActive = false;
    _isTouchingArena = false;
    enemyBullets.clearAll();
    playerBullets.clearAll();

    final prevBest = storageService.data.highScoreFor(stageNumber, difficulty);
    _isNewHighScore = scoreSystem.score > prevBest;
    storageService.recordStageClear(
      stageNumber: stageNumber,
      difficulty: difficulty,
      score: scoreSystem.score,
    );

    _playState = stageNumber >= SaveData.totalStages
        ? GamePlayState.finalVictory
        : GamePlayState.stageClear;
    audioService.playSfx(SfxEffect.victory);
    audioService.pauseBgm();
    pauseEngine();
    _pushHud(force: true);
  }

  void _triggerGameOver() {
    _isTouchingArena = false;
    final prevBest = storageService.data.highScoreFor(stageNumber, difficulty);
    _isNewHighScore = scoreSystem.score > prevBest;
    storageService.recordAttemptScore(
      stageNumber: stageNumber,
      difficulty: difficulty,
      score: scoreSystem.score,
    );

    _playState = GamePlayState.gameOver;
    audioService.pauseBgm();
    pauseEngine();
    _pushHud(force: true);
  }

  void _showBanner(String text, {double duration = 2.0}) {
    _bannerText = text;
    _bannerTimer = duration;
  }

  void _pushHud({bool force = false}) {
    final phase = stage.boss.phases[_bossPhaseIndex];
    final next = HudSnapshot(
      stageNumber: stageNumber,
      sectorName: stage.sectorName,
      stageTitle: stage.title,
      themeColorArgb: stage.themeColorArgb,
      difficulty: difficulty,
      score: scoreSystem.score,
      graze: scoreSystem.grazeCount,
      comboCount: scoreSystem.comboCount,
      comboMultiplier: scoreSystem.comboMultiplier,
      lives: _lives,
      bombs: _bombs,
      isFocused: _player.isFocused,
      bossActive: _bossActive,
      bossWarningActive: _bossWarningActive,
      bossName: stage.boss.name,
      bossSubtitle: stage.boss.subtitle,
      bossPhaseNumber: phase.phaseNumber,
      bossTotalPhases: stage.boss.phases.length,
      bossPhaseTitle: phase.title,
      bossIsSpellCard: phase.isSpellCard,
      bossHpRatio: _bossActive
          ? (_bossRefilling
              ? _bossComponent.hpRatio
              : (_bossPhaseHp / _bossPhaseMaxHp).clamp(0.0, 1.0))
          : 1.0,
      bossTimerSec: _bossTimerOrDefault(phase.durationSec),
      bossRefilling: _bossRefilling,
      resumeCountdown: _resumeCountdown,
      bannerText: _bannerText,
      activeEnemyBullets: enemyBullets.activeCount,
      enemyBulletCapacity: enemyBullets.capacity,
      playState: _playState,
      spellCardsCaptured: scoreSystem.spellCardsCaptured,
      isNewHighScore: _isNewHighScore,
      waveProgress: _bossActive ? 1.0 : _enemyManager.progress,
    );
    hudNotifier.value = next;
  }

  double _bossTimerOrDefault(double fallback) =>
      _bossActive ? _bossPhaseTimer : fallback;

  @override
  void onRemove() {
    hudNotifier.dispose();
    super.onRemove();
  }
}
