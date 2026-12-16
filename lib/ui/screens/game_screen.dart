import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/engine/arena_constants.dart';
import '../../domain/models/difficulty.dart';
import '../../domain/models/game_mode.dart';
import '../../domain/models/playable_character.dart';
import '../../domain/models/save_data.dart';
import '../../game/hud_snapshot.dart';
import '../../game/hypergrid_game.dart';
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';
import '../overlays/boss_dialogue_overlay.dart';
import '../overlays/game_hud_overlay.dart';
import '../overlays/game_result_overlays.dart';

/// Pantalla de combate que aloja `GameWidget`, gestos multitouch Opción 2 y pausa Android (RN-10, MNT-05).
///
/// Controles táctiles:
/// - 1 dedo: arrastre relativo y disparo automático continuo.
/// - 2.º dedo mantenido: modo FOCUS mientras permanezca apoyado.
/// - Doble toque rápido con 2.º dedo (<= 320 ms): activa BOMBA (*Grid Purge*).
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.stageNumber,
    required this.difficulty,
    this.mode = GameMode.campaign,
    this.character = PlayableCharacter.rei,
    this.practiceSpellPhaseIndex,
    required this.storageService,
    required this.audioService,
  });

  final int stageNumber;
  final Difficulty difficulty;
  final GameMode mode;
  final PlayableCharacter character;
  final int? practiceSpellPhaseIndex;
  final StorageService storageService;
  final AudioService audioService;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  static const int _secondFingerDoubleTapWindowMs = 320;

  late int _currentStage;
  late HypergridGame _game;
  ArcadeRunState? _arcadeState;
  int _arcadeRunId = 0;
  final List<int> _activePointers = [];
  int _lastSecondFingerDownMs = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentStage = widget.stageNumber;
    if (widget.mode.isArcade) {
      _arcadeState = const ArcadeRunState.initial();
    }
    _game = _buildGame(_currentStage);
  }

  HypergridGame _buildGame(int stageNum) {
    return HypergridGame(
      stageNumber: stageNum,
      difficulty: widget.difficulty,
      mode: widget.mode,
      character: widget.character,
      enableDialogueOverlay: true,
      practiceSpellPhaseIndex: widget.practiceSpellPhaseIndex,
      initialArcadeState: widget.mode.isArcade ? _arcadeState : null,
      storageService: widget.storageService,
      audioService: widget.audioService,
    );
  }

  void _resetTouchState() {
    _activePointers.clear();
    _lastSecondFingerDownMs = 0;
  }

  void _pauseGameCleanly() {
    _resetTouchState();
    _game.pauseGame();
  }

  Future<void> _updateQuickSettings(SettingsData next) async {
    await widget.storageService.updateSettings(next);
    await widget.audioService.applySettings(next);
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // RN-10: pausa automática cuando Android envía la app a segundo plano.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _pauseGameCleanly();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.audioService.playBgm(BgmTrack.menu);
    super.dispose();
  }

  void _goToNextStage() {
    if (_currentStage >= 6) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _resetTouchState();
      if (widget.mode.isArcade) {
        _arcadeState = _game.exportArcadeRunState();
      }
      _currentStage++;
      _game = _buildGame(_currentStage);
    });
  }

  void _restartCurrentMode() {
    if (widget.mode.isArcade) {
      setState(() {
        _resetTouchState();
        _arcadeRunId++;
        _currentStage = 1;
        _arcadeState = const ArcadeRunState.initial();
        _game = _buildGame(1);
      });
      return;
    }
    _resetTouchState();
    _game.restartStage();
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_game.playState != GamePlayState.playing) return;
    if (!_activePointers.contains(event.pointer)) {
      _activePointers.add(event.pointer);
    }

    if (_activePointers.length == 1) {
      _game.setArenaTouching(true);
      _game.setFocused(false);
    } else if (_activePointers.length >= 2) {
      // 2.º dedo mantenido -> activa modo FOCUS estilo Touhou de PC
      _game.setFocused(true);

      // Doble toque rápido del 2.º dedo -> activa BOMBA sin soltar el arrastre
      final now = DateTime.now().millisecondsSinceEpoch;
      if (_lastSecondFingerDownMs > 0 &&
          (now - _lastSecondFingerDownMs) <= _secondFingerDoubleTapWindowMs) {
        _lastSecondFingerDownMs = 0;
        _game.triggerBomb();
      } else {
        _lastSecondFingerDownMs = now;
      }
    }
  }

  void _handlePointerMove(PointerMoveEvent event, double renderScale) {
    if (_activePointers.isEmpty || event.pointer != _activePointers.first) {
      return;
    }
    if (renderScale <= 0) return;
    _game.applyRelativeScreenDrag(
      event.delta.dx / renderScale,
      event.delta.dy / renderScale,
    );
  }

  void _handlePointerUpOrCancel(int pointerId) {
    _activePointers.remove(pointerId);
    if (_activePointers.isEmpty) {
      _game.setArenaTouching(false);
      _game.setFocused(false);
    } else if (_activePointers.length == 1) {
      // Al levantar el 2.º dedo, vuelve a velocidad normal de inmediato
      _game.setFocused(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_game.playState == GamePlayState.playing) {
          _pauseGameCleanly();
        } else {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: HypergridTheme.bg,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final viewportW = constraints.maxWidth > 0 ? constraints.maxWidth : 360.0;
            final viewportH = constraints.maxHeight > 0 ? constraints.maxHeight : 640.0;
            final scaleX = viewportW / ArenaConstants.width;
            final scaleY = viewportH / ArenaConstants.height;
            final renderScale = scaleX < scaleY ? scaleX : scaleY;

            return Stack(
              fit: StackFit.expand,
              children: [
                // Capa de gestos multitouch Opción 2 (1 dedo mueve, 2.º dedo focus, doble toque 2.º bomba)
                Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _handlePointerDown,
                  onPointerMove: (event) => _handlePointerMove(event, renderScale),
                  onPointerUp: (event) => _handlePointerUpOrCancel(event.pointer),
                  onPointerCancel: (event) => _handlePointerUpOrCancel(event.pointer),
                  child: GameWidget<HypergridGame>(
                    key: ValueKey(
                      '${widget.mode.name}_${_arcadeRunId}_stage_${_currentStage}_spell_${widget.practiceSpellPhaseIndex ?? "none"}',
                    ),
                    game: _game,
                  ),
                ),

                // HUD superior limpio + botón de pausa Opción A (sin botones inferiores)
                GameHudOverlay(
                  hudNotifier: _game.hudNotifier,
                  onPause: _pauseGameCleanly,
                ),

                // Diálogo previo al jefe en Campaña (MNT-17)
                ValueListenableBuilder<HudSnapshot>(
                  valueListenable: _game.hudNotifier,
                  builder: (context, hud, _) {
                    return BossDialogueOverlay(
                      hud: hud,
                      onAdvance: _game.advanceDialogue,
                      onSkip: _game.skipDialogue,
                    );
                  },
                ),

                // Overlays modales (Pausa con submenú de ajustes / Victoria / Game Over)
                ValueListenableBuilder<HudSnapshot>(
                  valueListenable: _game.hudNotifier,
                  builder: (context, hud, _) {
                    return GameModalOverlay(
                      hud: hud,
                      settings: widget.storageService.data.settings,
                      onSettingsChanged: _updateQuickSettings,
                      onResume: _game.resumeGame,
                      onRestart: _restartCurrentMode,
                      onNextStage: _goToNextStage,
                      onExitToMenu: () => Navigator.of(context).pop(),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
