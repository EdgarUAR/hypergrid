import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/content/boss_dialogues.dart';
import '../domain/content/stages_catalog.dart';
import '../domain/engine/arena_constants.dart';
import '../domain/engine/bullet_pool.dart';
import '../domain/engine/collision_system.dart';
import '../domain/engine/pattern_runner.dart';
import '../domain/engine/power_item_pool.dart';
import '../domain/engine/score_system.dart';
import '../domain/models/difficulty.dart';
import '../domain/models/game_mode.dart';
import '../domain/models/playable_character.dart';
import '../domain/models/save_data.dart';
import '../domain/models/stage_models.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';
import 'components/bomb_effect_component.dart';
import 'components/boss_component.dart';
import 'components/bullet_renderer_component.dart';
import 'components/enemy_manager.dart';
import 'components/grid_background_component.dart';
import 'components/particle_pool_component.dart';
import 'components/player_component.dart';
import 'components/power_item_renderer_component.dart';
import 'hud_snapshot.dart';

/// Motor principal Flame de Hypergrid (D-01..D-04).
class HypergridGame extends FlameGame {
  HypergridGame({
    required this.stageNumber,
    required this.difficulty,
    required this.storageService,
    required this.audioService,
    this.mode = GameMode.campaign,
    this.character = PlayableCharacter.rei,
    this.enableDialogueOverlay = false,
    this.practiceSpellPhaseIndex,
    ArcadeRunState? initialArcadeState,
  })  : stage = StagesCatalog.byNumber(stageNumber),
        enemyBullets = BulletPool(
          capacity: difficulty.enemyBulletPoolCapacity,
        ),
        playerBullets = BulletPool(
          capacity: ArenaConstants.playerBulletPoolCapacity,
        ),
        scoreSystem = ScoreSystem(
          difficulty: difficulty,
          initialScore: mode.isArcade ? (initialArcadeState?.score ?? 0) : 0,
          initialGraze: mode.isArcade ? (initialArcadeState?.grazeCount ?? 0) : 0,
          initialCombo: mode.isArcade ? (initialArcadeState?.comboCount ?? 0) : 0,
          initialSpellCardsCaptured: mode.isArcade
              ? (initialArcadeState?.spellCardsCaptured ?? 0)
              : 0,
        ),
        _lives = practiceSpellPhaseIndex != null
            ? 1
            : (mode.isArcade && initialArcadeState != null
                ? initialArcadeState.lives.clamp(1, ArcadeRunState.maxLives)
                : ArenaConstants.initialLives),
        _bombs = practiceSpellPhaseIndex != null
            ? 0
            : (mode.isArcade && initialArcadeState != null
                ? initialArcadeState.bombs.clamp(0, ArcadeRunState.maxBombs)
                : ArenaConstants.initialBombs),
        _power = practiceSpellPhaseIndex != null
            ? 3.00
            : (mode.isArcade && initialArcadeState != null
                ? initialArcadeState.power
                    .clamp(ArenaConstants.minPower, ArenaConstants.maxPower)
                : ArenaConstants.minPower),
        _arcadeExtendIndex = mode.isArcade && initialArcadeState != null
            ? initialArcadeState.nextExtendIndex
                .clamp(0, ArcadeRunState.extendMilestones.length)
            : 0,
        hudNotifier = ValueNotifier<HudSnapshot>(
          _initialHud(
            StagesCatalog.byNumber(stageNumber),
            difficulty,
            mode: mode,
            character: character,
            practiceSpellPhaseIndex: practiceSpellPhaseIndex,
            initialArcadeState: initialArcadeState,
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
  final GameMode mode;
  final PlayableCharacter character;
  final bool enableDialogueOverlay;
  final int? practiceSpellPhaseIndex;

  bool get isSpellPractice => practiceSpellPhaseIndex != null;

  final StageDef stage;
  final BulletPool enemyBullets;
  final BulletPool playerBullets;
  final PowerItemPool powerItems = PowerItemPool();
  final ScoreSystem scoreSystem;
  final ValueNotifier<HudSnapshot> hudNotifier;

  late final GridBackgroundComponent _background;
  late final ParticlePoolComponent _particles;
  late final PowerItemRendererComponent _powerRenderer;
  late final EnemyManagerComponent _enemyManager;
  late final BossComponent _bossComponent;
  late final BombEffectComponent _bombEffect;
  late final BulletRendererComponent _bulletRenderer;
  late final PlayerComponent _player;

  // Estado de combate
  GamePlayState _playState = GamePlayState.playing;
  int _lives;
  int _bombs;
  double _power;
  int _arcadeExtendIndex;
  int _deathsInCurrentStage = 0;
  bool _isTouchingArena = false;
  double _fireCooldown = 0.0;
  double _bombActiveTimer = 0.0;
  double _bombDamageTick = 0.0;

  // Estado de jefe y fases (1..6)
  static const double bossPhaseRefillDurationSec = 0.90;
  static const double spellCutInDurationSec = 1.45;
  bool _bossWarningActive = false;
  double _bossWarningTimer = 0.0;
  bool _bossActive = false;
  bool _bossRefilling = false;
  double _bossRefillTimer = 0.0;
  double _spellCutInTimer = 0.0;
  String _spellCutInTitle = '';
  int _bossPhaseIndex = 0; // 0..5 -> fase 1..6
  double _bossPhaseHp = 1.0;
  double _bossPhaseMaxHp = 1.0;
  double _bossPhaseTimer = 0.0;
  double _bossPhaseElapsed = 0.0;
  bool _phaseCleanCapture = true;
  PatternRunner? _patternRunner;

  // Diálogo previo al jefe (MNT-17)
  List<DialogueLine> _dialogueLines = const [];
  int _dialogueIndex = 0;

  // Banner, throttling de HUD, háptica, sacudida de cámara y FPS (MNT-16)
  String? _bannerText;
  double _bannerTimer = 0.0;
  double _hudSyncAccum = 0.0;
  bool _isNewHighScore = false;
  double _shakeTimer = 0.0;
  double _shakeDuration = 0.22;
  double _shakeIntensity = 0.0;
  final math.Random _shakeRng = math.Random(42);
  int _fpsFrameCount = 0;
  double _fpsAccumSec = 0.0;
  double _currentFps = 60.0;

  GamePlayState get playState => _playState;
  double get power => _power;
  SettingsData get settings => storageService.data.settings;

  /// Exporta el estado acumulado para transferirlo al siguiente acto de Modo Arcade (MNT-13).
  ArcadeRunState exportArcadeRunState() {
    return ArcadeRunState(
      lives: _lives,
      bombs: _bombs,
      power: _power,
      score: scoreSystem.score,
      grazeCount: scoreSystem.grazeCount,
      comboCount: scoreSystem.comboCount,
      spellCardsCaptured: scoreSystem.spellCardsCaptured,
      nextExtendIndex: _arcadeExtendIndex,
    );
  }

  static HudSnapshot _initialHud(
    StageDef stage,
    Difficulty difficulty, {
    GameMode mode = GameMode.campaign,
    PlayableCharacter character = PlayableCharacter.rei,
    int? practiceSpellPhaseIndex,
    ArcadeRunState? initialArcadeState,
  }) {
    final isPractice = practiceSpellPhaseIndex != null;
    final phaseIdx = isPractice
        ? practiceSpellPhaseIndex.clamp(0, stage.boss.phases.length - 1)
        : 0;
    final phase = stage.boss.phases[phaseIdx];
    final initScore =
        !isPractice && mode.isArcade ? (initialArcadeState?.score ?? 0) : 0;
    final initGraze = !isPractice && mode.isArcade
        ? (initialArcadeState?.grazeCount ?? 0)
        : 0;
    final initCombo = !isPractice && mode.isArcade
        ? (initialArcadeState?.comboCount ?? 0)
        : 0;
    final initPower = isPractice
        ? 3.00
        : (mode.isArcade && initialArcadeState != null
            ? initialArcadeState.power
                .clamp(ArenaConstants.minPower, ArenaConstants.maxPower)
            : ArenaConstants.minPower);
    final initLives = isPractice
        ? 1
        : (mode.isArcade && initialArcadeState != null
            ? initialArcadeState.lives.clamp(1, ArcadeRunState.maxLives)
            : ArenaConstants.initialLives);
    final initBombs = isPractice
        ? 0
        : (mode.isArcade && initialArcadeState != null
            ? initialArcadeState.bombs.clamp(0, ArcadeRunState.maxBombs)
            : ArenaConstants.initialBombs);
    final initSc = !isPractice && mode.isArcade
        ? (initialArcadeState?.spellCardsCaptured ?? 0)
        : 0;
    final comboMult = (1.0 + initCombo * 0.05)
        .clamp(1.0, ScoreSystem.maxComboMultiplier)
        .toDouble();

    return HudSnapshot(
      stageNumber: stage.stageNumber,
      sectorName: stage.sectorName,
      stageTitle: stage.title,
      themeColorArgb: stage.themeColorArgb,
      difficulty: difficulty,
      score: initScore,
      graze: initGraze,
      comboCount: initCombo,
      comboMultiplier: comboMult,
      power: initPower,
      lives: initLives,
      bombs: initBombs,
      isFocused: false,
      bossActive: isPractice,
      bossWarningActive: false,
      bossName: stage.boss.name,
      bossSubtitle: stage.boss.subtitle,
      bossPhaseNumber: phase.phaseNumber,
      bossTotalPhases: stage.boss.phases.length,
      bossPhaseTitle: phase.title,
      bossIsSpellCard: phase.isSpellCard,
      bossHpRatio: 1.0,
      bossTimerSec: phase.durationSec,
      bossRefilling: false,
      bannerText: isPractice
          ? 'SPELL CARD // ${phase.title}'
          : '${stage.sectorName} // ${stage.title}',
      activeEnemyBullets: 0,
      enemyBulletCapacity: difficulty.enemyBulletPoolCapacity,
      playState: GamePlayState.playing,
      spellCardsCaptured: initSc,
      isNewHighScore: false,
      waveProgress: isPractice ? 1.0 : 0.0,
      mode: mode,
      character: character,
      isSpellPractice: isPractice,
    );
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    camera.viewfinder.anchor = Anchor.topLeft;

    _background = GridBackgroundComponent(
      stageNumber: stageNumber,
      themeColorArgb: stage.themeColorArgb,
    );
    _particles = ParticlePoolComponent();
    _powerRenderer = PowerItemRendererComponent(pool: powerItems);
    _player = PlayerComponent(character: character);
    _bombEffect = BombEffectComponent();
    _bossComponent = BossComponent(
      stageNumber: stageNumber,
      boss: stage.boss,
    );
    _enemyManager = EnemyManagerComponent(
      stage: stage,
      difficulty: difficulty,
      enemyBullets: enemyBullets,
      playerBullets: playerBullets,
      onEnemyKilled: (x, y, colorArgb, basePts, {required bool isMiniBoss}) {
        scoreSystem.addEnemyKill(basePts);
        if (isMiniBoss) {
          _particles.burst(x, y, colorArgb, count: 28, speed: 200);
          _particles.spawnShockwave(
            x,
            y,
            stage.themeColorArgb,
            maxRadius: 210,
            speed: 380,
          );
          for (final vx in const [-52.0, -18.0, 18.0, 52.0]) {
            powerItems.spawn(
              x: x + vx * 0.25,
              y: y,
              vx: vx,
              vy: -90,
              isLarge: true,
            );
          }
          _showBanner('GUARDIÁN INTERMEDIO DERROTADO', duration: 2.0);
          audioService.playSfx(SfxEffect.victory);
          _triggerHaptic();
          _triggerShake(4.5, 0.20);
        } else {
          _particles.burst(x, y, colorArgb, count: 14, speed: 145);
          powerItems.spawn(x: x - 8, y: y, vx: -24, vy: -80);
          powerItems.spawn(x: x + 8, y: y, vx: 24, vy: -80);
          audioService.playSfx(SfxEffect.enemyDeath);
        }
      },
      onEnemyHit: () => audioService.playSfx(SfxEffect.hit),
      onMiniBossSpawned: () {
        _showBanner('¡GUARDIÁN INTERMEDIO!', duration: 2.0);
        audioService.playSfx(SfxEffect.spell);
      },
      onSplashBurst: (sx, sy, colorArgb) {
        _particles.burst(sx, sy, colorArgb, count: 10, speed: 135);
      },
    );
    _bulletRenderer = BulletRendererComponent(
      playerBullets: playerBullets,
      enemyBullets: enemyBullets,
    );

    world.addAll([
      _background,
      _particles,
      _powerRenderer,
      if (!isSpellPractice) _enemyManager,
      _bossComponent,
      _bombEffect,
      _bulletRenderer,
      _player,
    ]);

    if (isSpellPractice) {
      _startSpellPracticeSession();
    } else {
      _showBanner('${stage.sectorName} // ${stage.title}', duration: 2.6);
      audioService.playBgm(BgmTrack.forStage(stageNumber));
      audioService.preloadBgm(BgmTrack.forBossStage(stageNumber));
      _pushHud(force: true);
    }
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
      sensitivity: settings.touchSensitivity * character.moveSpeedMultiplier,
      isFocused: _player.isFocused,
    );
    _player.x = next.x;
    _player.y = next.y;
    _player.applyTiltFromDelta(dxLogical);
  }

  /// Activa o desactiva directamente el modo focus (gesto 2.º dedo Opción 2, MNT-05).
  void setFocused(bool focused) {
    if (_playState != GamePlayState.playing) return;
    if (_player.isFocused == focused) return;
    _player.isFocused = focused;
    _pushHud(force: true);
  }

  /// Alterna modo focus (conservado para compatibilidad de pruebas unitarias).
  void toggleFocus() {
    if (_playState != GamePlayState.playing) return;
    _player.isFocused = !_player.isFocused;
    _pushHud(force: true);
  }

  /// Activa la bomba única del personaje seleccionado (RF-08, RF-14, RN-06, MNT-15).
  void triggerBomb() {
    if (_playState != GamePlayState.playing) return;
    if (_bombs <= 0 || _bombActiveTimer > 0) return;

    _bombs--;
    final duration = character.bombDurationSec;
    _bombActiveTimer = duration;
    _bombDamageTick = 0.0;
    _player.invulnerableTimer = math.max(
      _player.invulnerableTimer,
      duration,
    );
    _phaseCleanCapture = false; // RN-06: anula bono de captura limpia

    final cleared = enemyBullets.clearAll();
    scoreSystem.addBombBulletClear(cleared);
    if (character == PlayableCharacter.sakuya && cleared > 0) {
      // Reloj Lunar otorga +80% de puntos extra por las balas detenidas
      scoreSystem.addBombBulletClear((cleared * 0.8).round());
    }

    final initialWaveDmg = switch (character) {
      PlayableCharacter.homura => 520.0,
      PlayableCharacter.yomi => 460.0,
      _ => 420.0,
    };
    _enemyManager.applyBombDamage(initialWaveDmg);

    // Lanzar ráfagas iniciales exclusivas según personaje
    if (character == PlayableCharacter.sakuya) {
      for (int i = 0; i < 18; i++) {
        final a = (math.pi * 2 * i) / 18;
        playerBullets.spawn(
          x: _player.x,
          y: _player.y,
          vx: math.cos(a) * 520,
          vy: math.sin(a) * 520,
          radius: 4.2,
          shape: BulletShape.needle,
          colorArgb: character.primaryColorArgb,
          damage: 14.0,
        );
      }
    } else if (character == PlayableCharacter.suiren) {
      for (int i = 0; i < 20; i++) {
        final a = (math.pi * 2 * i) / 20;
        playerBullets.spawn(
          x: _player.x,
          y: _player.y,
          vx: math.cos(a) * 460,
          vy: math.sin(a) * 460,
          radius: 4.2,
          shape: BulletShape.shard,
          colorArgb: character.primaryColorArgb,
          damage: 12.0,
          angularVel: 1.6,
        );
      }
    }

    _bombEffect.trigger(
      character: character,
      durationSec: duration,
      originX: _player.x,
      originY: _player.y,
    );

    _particles.spawnShockwave(
      _player.x,
      _player.y,
      character.primaryColorArgb,
      maxRadius: 430,
      speed: 560,
    );
    _particles.burst(
      _player.x,
      _player.y,
      character.secondaryColorArgb,
      count: 28,
      speed: 220,
    );
    _showBanner(
      'BOMBA // ${character.bombName.toUpperCase()} (+$cleared)',
      duration: 1.6,
    );
    audioService.playSfx(SfxEffect.bomb);
    _triggerHaptic();
    _triggerShake(5.5, 0.24);
    _pushHud(force: true);
  }

  void pauseGame() {
    if (_playState != GamePlayState.playing) return;
    _playState = GamePlayState.paused;
    _isTouchingArena = false;
    _player.isFocused = false;
    _resetShake();
    pauseEngine();
    audioService.pauseBgm();
    _pushHud(force: true);
  }

  void resumeGame() {
    if (_playState != GamePlayState.paused) return;
    _playState = GamePlayState.playing;
    resumeEngine();
    audioService.resumeBgm();
    _pushHud(force: true);
  }

  void _startSpellPracticeSession() {
    final targetPhase =
        practiceSpellPhaseIndex!.clamp(0, stage.boss.phases.length - 1);
    _bossActive = true;
    _bossWarningActive = false;
    _bossComponent.visible = true;
    _bossComponent.x = ArenaConstants.width * 0.5;
    _bossComponent.y = 116.0;
    audioService.playBgm(BgmTrack.forBossStage(stageNumber));
    _startBossPhase(targetPhase);
  }

  /// Avanza una línea del diálogo previo al jefe o inicia el combate al concluir (MNT-17).
  void advanceDialogue() {
    if (_playState != GamePlayState.dialogue) return;
    if (_dialogueIndex + 1 < _dialogueLines.length) {
      _dialogueIndex++;
      audioService.playSfx(SfxEffect.graze);
      _pushHud(force: true);
    } else {
      _finishDialogueAndStartBoss();
    }
  }

  /// Omite el diálogo previo al jefe y comienza la fase 1 inmediatamente (MNT-17).
  void skipDialogue() {
    if (_playState != GamePlayState.dialogue) return;
    _finishDialogueAndStartBoss();
  }

  void _finishDialogueAndStartBoss() {
    _dialogueLines = const [];
    _dialogueIndex = 0;
    _playState = GamePlayState.playing;
    resumeEngine();
    _startBossPhase(0);
  }

  void restartStage() {
    enemyBullets.clearAll();
    playerBullets.clearAll();
    powerItems.clearAll();
    _particles.clear();
    _enemyManager.reset();
    _player.reset();
    scoreSystem.reset();

    _lives = isSpellPractice ? 1 : ArenaConstants.initialLives;
    _bombs = isSpellPractice ? 0 : ArenaConstants.initialBombs;
    _power = isSpellPractice ? 3.00 : ArenaConstants.minPower;
    _arcadeExtendIndex = 0;
    _deathsInCurrentStage = 0;
    _isTouchingArena = false;
    _fireCooldown = 0.0;
    _bombActiveTimer = 0.0;
    _bossWarningActive = false;
    _bossWarningTimer = 0.0;
    _bossActive = false;
    _bossRefilling = false;
    _bossRefillTimer = 0.0;
    _spellCutInTimer = 0.0;
    _spellCutInTitle = '';
    _bossComponent.visible = false;
    _bossComponent.isSpellCard = false;
    _bombEffect.clear();
    _resetShake();
    _background.spellCardActive = false;
    _bossPhaseIndex = 0;
    _patternRunner = null;
    _dialogueLines = const [];
    _dialogueIndex = 0;
    _isNewHighScore = false;
    _playState = GamePlayState.playing;

    resumeEngine();
    if (isSpellPractice) {
      _startSpellPracticeSession();
      return;
    }
    _showBanner('${stage.sectorName} // ${stage.title}', duration: 2.4);
    audioService.playBgm(BgmTrack.forStage(stageNumber));
    _pushHud(force: true);
  }

  @override
  void update(double dt) {
    final clampedDt = dt.clamp(0.0, 0.05).toDouble();
    super.update(clampedDt);

    if (_playState != GamePlayState.playing) return;

    // Medición suave de FPS reales para el monitor opcional en HUD (MNT-16)
    _fpsFrameCount++;
    _fpsAccumSec += dt > 0 ? dt : 0.0166;
    if (_fpsAccumSec >= 0.40) {
      _currentFps = (_fpsFrameCount / _fpsAccumSec).clamp(1.0, 120.0);
      _fpsFrameCount = 0;
      _fpsAccumSec = 0.0;
    }

    // Sacudida breve de cámara con retorno exacto a Vector2.zero()
    if (_shakeTimer > 0.0) {
      _shakeTimer = math.max(0.0, _shakeTimer - clampedDt);
      if (_shakeTimer <= 0.0) {
        _resetShake();
      } else {
        final decay = (_shakeTimer / _shakeDuration).clamp(0.0, 1.0);
        final mag = _shakeIntensity * decay;
        camera.viewfinder.position = Vector2(
          (_shakeRng.nextDouble() * 2 - 1) * mag,
          (_shakeRng.nextDouble() * 2 - 1) * mag,
        );
      }
    }

    scoreSystem.tick(clampedDt);

    if (_bannerTimer > 0) {
      _bannerTimer -= clampedDt;
      if (_bannerTimer <= 0) {
        _bannerText = null;
      }
    }

    var forceSpellCutInSync = false;
    if (_spellCutInTimer > 0) {
      _spellCutInTimer = math.max(0.0, _spellCutInTimer - clampedDt);
      if (_spellCutInTimer == 0.0) {
        forceSpellCutInSync = true;
      }
    }

    // Disparo automático del jugador mientras mantiene contacto (RF-06)
    _fireCooldown -= clampedDt;
    if (_isTouchingArena && _fireCooldown <= 0) {
      _fireCooldown = character.fireIntervalSec;
      _firePlayerWeapons();
    }

    // Cristales guiados de Rei en modo Normal (MNT-15)
    if (character == PlayableCharacter.rei && !_player.isFocused) {
      final target = _bossActive
          ? (x: _bossComponent.x, y: _bossComponent.y)
          : _enemyManager.nearestEnemyTo(_player.x, _player.y);
      if (target != null) {
        playerBullets.steerHomingBullets(
          targetX: target.x,
          targetY: target.y,
          dt: clampedDt,
          turnRate: 6.2,
        );
      }
    }

    // Daño sostenido y limpieza continua durante bomba activa (RF-14, MNT-15)
    if (_bombActiveTimer > 0) {
      _bombActiveTimer -= clampedDt;
      _bombDamageTick -= clampedDt;
      _bombEffect.updateOrigin(_player.x, _player.y);
      final extraCleared = enemyBullets.clearAll();
      if (extraCleared > 0) {
        scoreSystem.addBombBulletClear(extraCleared);
        if (character == PlayableCharacter.sakuya) {
          scoreSystem.addBombBulletClear((extraCleared * 0.8).round());
        }
      }
      if (_bombDamageTick <= 0) {
        _bombDamageTick = 0.18;
        final waveTickDmg =
            character == PlayableCharacter.homura ? 185.0 : 140.0;
        _enemyManager.applyBombDamage(waveTickDmg);
        if (_bossActive) {
          final isKurohaAligned = character == PlayableCharacter.kuroha &&
              (_bossComponent.x - _player.x).abs() <= 64.0;
          _damageBoss(isKurohaAligned ? 235.0 : 165.0);
        }
      }
      if (_bombActiveTimer <= 0 && character == PlayableCharacter.yomi) {
        // Pulso final de Eclipse Total
        _enemyManager.applyBombDamage(280.0);
        if (_bossActive) {
          _damageBoss(220.0);
        }
        _particles.spawnShockwave(
          ArenaConstants.width * 0.5,
          ArenaConstants.height * 0.42,
          character.primaryColorArgb,
          maxRadius: 340,
          speed: 520,
        );
      }
    }

    // Actualizar pools
    playerBullets.update(clampedDt);
    enemyBullets.update(clampedDt);

    // Ítems de Poder (atracción magnética y subida de nivel 1.00 -> 4.00, MNT-07)
    final pRes = powerItems.updateAndCollect(
      dt: clampedDt,
      playerX: _player.x,
      playerY: _player.y,
      isFocused: _player.isFocused,
      currentPower: _power,
    );
    if (pRes.collectedCount > 0) {
      final prevTier = _power.floor();
      _power = (_power + pRes.gainedPower)
          .clamp(ArenaConstants.minPower, ArenaConstants.maxPower);
      if (pRes.bonusScore > 0) {
        scoreSystem.score += pRes.bonusScore;
      }
      final nextTier = _power.floor();
      if (nextTier > prevTier) {
        _showBanner(
          nextTier >= 4
              ? '¡PODER MÁXIMO 4.00!'
              : '¡PODER NIVEL $nextTier!',
          duration: 1.4,
        );
        audioService.playSfx(
          nextTier >= 4 ? SfxEffect.phaseClear : SfxEffect.powerup,
        );
      } else {
        audioService.playSfx(SfxEffect.powerup);
      }
      _pushHud(force: true);
    }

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

    _checkArcadeExtends();

    _hudSyncAccum += clampedDt;
    final syncInterval = _spellCutInTimer > 0 ? 0.03 : 0.08;
    if (forceSpellCutInSync || _hudSyncAccum >= syncInterval) {
      _hudSyncAccum = 0.0;
      _pushHud();
    }
  }

  /// Otorga vidas extra (1UP) o bomba extra al alcanzar hitos de puntaje en Modo Arcade (MNT-13).
  void _checkArcadeExtends() {
    if (!mode.isArcade) return;
    while (_arcadeExtendIndex < ArcadeRunState.extendMilestones.length &&
        scoreSystem.score >=
            ArcadeRunState.extendMilestones[_arcadeExtendIndex]) {
      _arcadeExtendIndex++;
      if (_lives < ArcadeRunState.maxLives) {
        _lives++;
        _showBanner('¡VIDA EXTRA (1UP)!', duration: 2.2);
        audioService.playSfx(SfxEffect.victory);
        _triggerHaptic(light: true);
        _pushHud(force: true);
      } else if (_bombs < ArcadeRunState.maxBombs) {
        _bombs++;
        _showBanner('¡BOMBA EXTRA!', duration: 2.0);
        audioService.playSfx(SfxEffect.phaseClear);
        _pushHud(force: true);
      }
    }
  }

  void _firePlayerWeapons() {
    audioService.playSfx(SfxEffect.shot);
    final tier = _power.floor().clamp(1, 4);
    final focused = _player.isFocused;

    switch (character) {
      case PlayableCharacter.rei:
        _fireReiWeapons(tier: tier, focused: focused);
      case PlayableCharacter.kuroha:
        _fireKurohaWeapons(tier: tier, focused: focused);
      case PlayableCharacter.sakuya:
        _fireSakuyaWeapons(tier: tier, focused: focused);
      case PlayableCharacter.homura:
        _fireHomuraWeapons(tier: tier, focused: focused);
      case PlayableCharacter.suiren:
        _fireSuirenWeapons(tier: tier, focused: focused);
      case PlayableCharacter.yomi:
        _fireYomiWeapons(tier: tier, focused: focused);
    }
  }

  void _fireReiWeapons({required int tier, required bool focused}) {
    final ofudaDamage = switch (tier) {
      1 => 10.0,
      2 => 9.0,
      3 => 9.0,
      _ => 8.0,
    };

    if (focused) {
      final ofudaOffsets = tier >= 4
          ? const [-10.0, -5.0, 0.0, 5.0, 10.0]
          : const [-6.0, 0.0, 6.0];
      for (final ox in ofudaOffsets) {
        playerBullets.spawn(
          x: _player.x + ox,
          y: _player.y - 14,
          vx: 0,
          vy: -615,
          radius: 4.0,
          shape: BulletShape.needle,
          colorArgb: 0xFFFFD584,
          damage: ofudaDamage,
        );
      }
    } else {
      final ofudaAngles = tier >= 4
          ? const [
              -math.pi / 2 - 0.24,
              -math.pi / 2 - 0.12,
              -math.pi / 2,
              -math.pi / 2 + 0.12,
              -math.pi / 2 + 0.24,
            ]
          : const [-math.pi / 2 - 0.14, -math.pi / 2, -math.pi / 2 + 0.14];
      for (final angle in ofudaAngles) {
        playerBullets.spawn(
          x: _player.x,
          y: _player.y - 12,
          vx: math.cos(angle) * 580,
          vy: math.sin(angle) * 580,
          radius: 4.0,
          shape: BulletShape.needle,
          colorArgb: 0xFFFFD584,
          damage: ofudaDamage,
        );
      }
    }

    // Cristales celestes teledirigidos en modo Normal (MNT-15)
    if (tier >= 2) {
      final crystalDamage = tier == 2 ? 5.5 : (tier == 3 ? 5.0 : 4.5);
      final spreadPairs = tier >= 3 ? const [11.0, 20.0] : const [14.0];
      for (final offset in spreadPairs) {
        for (final side in const [-1.0, 1.0]) {
          final sx = _player.x + side * (focused ? offset * 0.65 : offset);
          final vx = focused ? 0.0 : side * (offset * 5.2);
          playerBullets.spawn(
            x: sx,
            y: _player.y - 8,
            vx: vx,
            vy: -560,
            radius: 3.8,
            shape: BulletShape.diamond,
            colorArgb: 0xFF7DD3FC,
            damage: crystalDamage,
            homing: !focused,
          );
        }
      }
    }
  }

  void _fireKurohaWeapons({required int tier, required bool focused}) {
    // Láser estelar central de alto daño directo
    final beamOffsets = focused
        ? (tier >= 3 ? const [-6.0, 0.0, 6.0] : const [-3.5, 3.5])
        : (tier >= 4 ? const [-7.0, 0.0, 7.0] : const [0.0]);
    final beamDmg = focused ? 13.5 : 12.0;
    for (final ox in beamOffsets) {
      playerBullets.spawn(
        x: _player.x + ox,
        y: _player.y - 16,
        vx: 0,
        vy: -680,
        radius: 4.2,
        shape: BulletShape.beamPulse,
        colorArgb: 0xFFFDE047,
        damage: beamDmg,
      );
    }

    // Estrellas laterales violetas
    final starPairs = tier >= 4
        ? const [12.0, 22.0]
        : (tier >= 2 ? const [14.0] : const <double>[]);
    for (final off in starPairs) {
      for (final side in const [-1.0, 1.0]) {
        playerBullets.spawn(
          x: _player.x + side * (focused ? off * 0.55 : off),
          y: _player.y - 8,
          vx: focused ? 0.0 : side * off * 5.0,
          vy: -600,
          radius: 3.8,
          shape: BulletShape.diamond,
          colorArgb: 0xFFC084FC,
          damage: 6.2,
        );
      }
    }
  }

  void _fireSakuyaWeapons({required int tier, required bool focused}) {
    if (focused) {
      final offsets = tier >= 4
          ? const [-12.0, -6.0, 0.0, 6.0, 12.0]
          : (tier >= 2
              ? const [-9.0, -3.0, 3.0, 9.0]
              : const [-5.0, 0.0, 5.0]);
      for (final ox in offsets) {
        playerBullets.spawn(
          x: _player.x + ox,
          y: _player.y - 12,
          vx: 0,
          vy: -650,
          radius: 3.6,
          shape: BulletShape.needle,
          colorArgb: 0xFF93C5FD,
          damage: 7.4,
        );
      }
    } else {
      final count = tier == 1 ? 3 : (tier == 2 ? 5 : (tier == 3 ? 7 : 9));
      const spread = 0.72;
      final start = -math.pi / 2 - spread * 0.5;
      final step = spread / (count - 1);
      for (int i = 0; i < count; i++) {
        final a = start + step * i;
        playerBullets.spawn(
          x: _player.x,
          y: _player.y - 10,
          vx: math.cos(a) * 610,
          vy: math.sin(a) * 610,
          radius: 3.6,
          shape: BulletShape.needle,
          colorArgb: i.isEven ? 0xFF93C5FD : 0xFFE2E8F0,
          damage: tier >= 3 ? 5.2 : 6.4,
        );
      }
    }
  }

  void _fireHomuraWeapons({required int tier, required bool focused}) {
    // Esferas ígneas con explosión de área (splashRadius)
    final orbCount = focused ? (tier >= 3 ? 3 : 2) : (tier >= 4 ? 3 : 2);
    final orbDmg = focused ? 13.0 : 11.5;
    for (int i = 0; i < orbCount; i++) {
      final spreadOffset = orbCount == 1 ? 0.0 : (i - (orbCount - 1) * 0.5);
      final vx = focused ? spreadOffset * 10.0 : spreadOffset * 70.0;
      playerBullets.spawn(
        x: _player.x + spreadOffset * 10.0,
        y: _player.y - 14,
        vx: vx,
        vy: -510,
        radius: 5.2,
        shape: BulletShape.orb,
        colorArgb: 0xFFFF7849,
        damage: orbDmg,
        splashRadius: 54.0,
      );
    }

    if (tier >= 2) {
      for (final side in const [-1.0, 1.0]) {
        playerBullets.spawn(
          x: _player.x + side * 14,
          y: _player.y - 8,
          vx: focused ? 0.0 : side * 95.0,
          vy: -560,
          radius: 3.8,
          shape: BulletShape.shard,
          colorArgb: 0xFFFFD166,
          damage: 5.8,
        );
      }
    }
  }

  void _fireSuirenWeapons({required int tier, required bool focused}) {
    final centerCols = focused
        ? (tier >= 3 ? const [-7.0, 0.0, 7.0] : const [-4.5, 4.5])
        : const [-5.0, 5.0];
    for (final ox in centerCols) {
      playerBullets.spawn(
        x: _player.x + ox,
        y: _player.y - 12,
        vx: 0,
        vy: -620,
        radius: 3.6,
        shape: BulletShape.shard,
        colorArgb: 0xFF34D399,
        damage: focused ? 9.0 : 7.8,
      );
    }

    if (!focused || tier >= 2) {
      final wings = tier >= 3 ? const [12.0, 22.0] : const [14.0];
      for (final w in wings) {
        for (final side in const [-1.0, 1.0]) {
          playerBullets.spawn(
            x: _player.x + side * w * 0.6,
            y: _player.y - 8,
            vx: focused ? side * 38.0 : side * w * 7.2,
            vy: -540,
            radius: 3.6,
            shape: BulletShape.shard,
            colorArgb: 0xFF67E8F9,
            damage: 5.0,
            angularVel: focused ? 0.0 : -side * 0.65,
            bouncesLeft: focused ? 0 : 1,
          );
        }
      }
    }
  }

  void _fireYomiWeapons({required int tier, required bool focused}) {
    // Rayos gemelos perforantes (atraviesan múltiples enemigos en columna)
    final beamOffsets = focused
        ? (tier >= 3 ? const [-8.0, 0.0, 8.0] : const [-5.0, 5.0])
        : (tier >= 4 ? const [-14.0, -5.0, 5.0, 14.0] : const [-9.0, 9.0]);
    final beamDmg = focused ? 10.5 : 9.5;
    for (final ox in beamOffsets) {
      playerBullets.spawn(
        x: _player.x + ox,
        y: _player.y - 14,
        vx: 0,
        vy: -630,
        radius: 4.0,
        shape: BulletShape.beamPulse,
        colorArgb: 0xFFA855F7,
        damage: beamDmg,
        pierceLeft: 2,
      );
    }

    if (tier >= 2) {
      for (final side in const [-1.0, 1.0]) {
        playerBullets.spawn(
          x: _player.x + side * (focused ? 12.0 : 18.0),
          y: _player.y - 8,
          vx: focused ? 0.0 : side * 78.0,
          vy: -560,
          radius: 3.6,
          shape: BulletShape.diamond,
          colorArgb: 0xFFF472B6,
          damage: 5.5,
        );
      }
    }
  }

  void _startBossEncounter() {
    enemyBullets.clearAll();
    playerBullets.clearAll();
    _bossActive = true;
    _bossComponent.visible = true;
    _bossComponent.x = ArenaConstants.width * 0.5;
    _bossComponent.y = enableDialogueOverlay &&
            !isSpellPractice &&
            !mode.isArcade &&
            settings.bossDialoguesEnabled
        ? 118.0
        : -30.0;

    if (enableDialogueOverlay &&
        !isSpellPractice &&
        !mode.isArcade &&
        settings.bossDialoguesEnabled) {
      _dialogueLines = BossDialoguesCatalog.linesFor(
        stageNumber: stageNumber,
        character: character,
      );
      _dialogueIndex = 0;
      _isTouchingArena = false;
      _player.isFocused = false;
      _resetShake();
      _playState = GamePlayState.dialogue;
      pauseEngine();
      _pushHud(force: true);
      return;
    }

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
      _bossComponent.triggerSpellCardAnimation();
      _background.triggerSpellCardFlash();
      _spellCutInTimer = spellCutInDurationSec;
      _spellCutInTitle = phase.title;
      _showBanner('SPELL CARD // ${phase.title}', duration: 2.5);
      _particles.burst(
        _bossComponent.x,
        _bossComponent.y,
        stage.boss.primaryColorArgb,
        count: 34,
        speed: 230,
      );
      _particles.spawnShockwave(
        _bossComponent.x,
        _bossComponent.y,
        stage.boss.primaryColorArgb,
        maxRadius: 260,
        speed: 440,
      );
      _particles.spawnShockwave(
        _bossComponent.x,
        _bossComponent.y,
        0xFFE6B86A,
        maxRadius: 190,
        speed: 360,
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

    if (isSpellPractice) {
      if (timedOut) {
        _triggerGameOver();
      } else {
        _completeSpellPractice();
      }
      return;
    }

    // RN-07: secuencia estricta 1 -> 2 -> 3 -> 4 -> 5 -> 6 (con rellenado animado Opción 2)
    if (_bossPhaseIndex + 1 < stage.boss.phases.length) {
      for (final vx in [-56.0, -20.0, 20.0, 56.0]) {
        powerItems.spawn(
          x: _bossComponent.x + vx * 0.3,
          y: _bossComponent.y,
          vx: vx,
          vy: -85,
          isLarge: true,
        );
      }
      audioService.playSfx(SfxEffect.phaseClear);
      _triggerHaptic();
      _triggerShake(4.8, 0.22);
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
    _deathsInCurrentStage++;
    _power = (_power - ArenaConstants.powerLossOnHit)
        .clamp(ArenaConstants.minPower, ArenaConstants.maxPower);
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
    _triggerHaptic(heavy: true);
    _triggerShake(6.0, 0.26);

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

  void _completeSpellPractice() {
    _bossActive = false;
    _spellCutInTimer = 0.0;
    _resetShake();
    _bossComponent.visible = false;
    _background.spellCardActive = false;
    _isTouchingArena = false;
    enemyBullets.clearAll();
    playerBullets.clearAll();
    _isNewHighScore = false;
    _playState = GamePlayState.stageClear;
    audioService.playSfx(SfxEffect.victory);
    audioService.pauseBgm();
    pauseEngine();
    _pushHud(force: true);
  }

  void _completeStage() {
    _bossActive = false;
    _spellCutInTimer = 0.0;
    _resetShake();
    _bossComponent.visible = false;
    _background.spellCardActive = false;
    _isTouchingArena = false;
    enemyBullets.clearAll();
    playerBullets.clearAll();

    if (mode.isArcade) {
      final noMiss = _deathsInCurrentStage == 0;
      scoreSystem.addArcadeStageClearBonus(
        stageNumber: stageNumber,
        noMiss: noMiss,
      );
      _checkArcadeExtends();
      if (noMiss && stageNumber < SaveData.totalStages) {
        if (_lives < ArcadeRunState.maxLives) {
          _lives++;
          _showBanner('ACTO LIMPIO · +1 VIDA', duration: 2.2);
        } else if (_bombs < ArcadeRunState.maxBombs) {
          _bombs++;
        }
      }

      if (stageNumber >= SaveData.totalStages) {
        final prevBest = storageService.data.bestArcadeScoreFor(difficulty);
        _isNewHighScore = scoreSystem.score > prevBest;
        storageService.recordArcadeRun(
          difficulty: difficulty,
          score: scoreSystem.score,
          stageReached: SaveData.totalStages,
          cleared: true,
          spellCardsCaptured: scoreSystem.spellCardsCaptured,
          characterId: character.id,
        );
        _playState = GamePlayState.finalVictory;
      } else {
        _isNewHighScore = false;
        _playState = GamePlayState.stageClear;
      }
    } else {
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
    }
    audioService.playSfx(SfxEffect.victory);
    audioService.pauseBgm();
    pauseEngine();
    _pushHud(force: true);
  }

  void _triggerGameOver() {
    _isTouchingArena = false;
    _resetShake();
    if (isSpellPractice) {
      _isNewHighScore = false;
    } else if (mode.isArcade) {
      final prevBest = storageService.data.bestArcadeScoreFor(difficulty);
      _isNewHighScore = scoreSystem.score > 0 && scoreSystem.score > prevBest;
      storageService.recordArcadeRun(
        difficulty: difficulty,
        score: scoreSystem.score,
        stageReached: stageNumber,
        cleared: false,
        spellCardsCaptured: scoreSystem.spellCardsCaptured,
        characterId: character.id,
      );
    } else {
      final prevBest = storageService.data.highScoreFor(stageNumber, difficulty);
      _isNewHighScore = scoreSystem.score > prevBest;
      storageService.recordAttemptScore(
        stageNumber: stageNumber,
        difficulty: difficulty,
        score: scoreSystem.score,
      );
    }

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
    final currentDialogue = (_playState == GamePlayState.dialogue &&
            _dialogueIndex >= 0 &&
            _dialogueIndex < _dialogueLines.length)
        ? _dialogueLines[_dialogueIndex]
        : null;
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
      power: _power,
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
      bannerText: _bannerText,
      activeEnemyBullets: enemyBullets.activeCount,
      enemyBulletCapacity: enemyBullets.capacity,
      playState: _playState,
      spellCardsCaptured: scoreSystem.spellCardsCaptured,
      isNewHighScore: _isNewHighScore,
      waveProgress: _bossActive ? 1.0 : _enemyManager.progress,
      mode: mode,
      character: character,
      spellCutInProgress: _spellCutInTimer > 0.0
          ? (1.0 - _spellCutInTimer / spellCutInDurationSec).clamp(0.01, 1.0)
          : 0.0,
      spellCutInTitle: _spellCutInTitle,
      fps: _currentFps,
      showFps: settings.showFpsCounter,
      isSpellPractice: isSpellPractice,
      dialogueSpeaker: currentDialogue?.speaker ?? '',
      dialogueText: currentDialogue?.text ?? '',
      dialogueIsBoss: currentDialogue?.isBoss ?? false,
      dialogueIndex: _dialogueIndex,
      dialogueTotal: _dialogueLines.length,
    );
    hudNotifier.value = next;
  }

  void _triggerHaptic({bool heavy = false, bool light = false}) {
    if (!settings.hapticsEnabled) return;
    try {
      if (heavy) {
        HapticFeedback.heavyImpact();
      } else if (light) {
        HapticFeedback.lightImpact();
      } else {
        HapticFeedback.mediumImpact();
      }
    } catch (_) {}
  }

  void _triggerShake(double intensity, double durationSec) {
    if (!settings.screenShakeEnabled) return;
    _shakeIntensity = math.max(_shakeIntensity, intensity);
    _shakeDuration = durationSec;
    _shakeTimer = math.max(_shakeTimer, durationSec);
  }

  void _resetShake() {
    _shakeTimer = 0.0;
    _shakeIntensity = 0.0;
    if (isLoaded) {
      camera.viewfinder.position = Vector2.zero();
    }
  }

  double _bossTimerOrDefault(double fallback) =>
      _bossActive ? _bossPhaseTimer : fallback;

  @override
  void onRemove() {
    hudNotifier.dispose();
    super.onRemove();
  }
}
