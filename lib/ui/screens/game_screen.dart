import 'dart:async';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/engine/arena_constants.dart';
import '../../domain/models/difficulty.dart';
import '../../domain/models/save_data.dart';
import '../../game/hud_snapshot.dart';
import '../../game/hypergrid_game.dart';
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';
import '../overlays/game_hud_overlay.dart';
import '../overlays/game_result_overlays.dart';

/// Pantalla de combate que aloja `GameWidget`, multitouch y pausa automática Android (RN-10).
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.stageNumber,
    required this.difficulty,
    required this.storageService,
    required this.audioService,
  });

  final int stageNumber;
  final Difficulty difficulty;
  final StorageService storageService;
  final AudioService audioService;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late int _currentStage;
  late HypergridGame _game;
  int? _activeDragPointerId;
  Timer? _resumeTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentStage = widget.stageNumber;
    _game = _buildGame(_currentStage);
  }

  HypergridGame _buildGame(int stageNum) {
    return HypergridGame(
      stageNumber: stageNum,
      difficulty: widget.difficulty,
      storageService: widget.storageService,
      audioService: widget.audioService,
    );
  }

  void _cancelResumeTimer() {
    _resumeTimer?.cancel();
    _resumeTimer = null;
  }

  void _pauseGameCleanly() {
    _cancelResumeTimer();
    _activeDragPointerId = null;
    _game.pauseGame();
  }

  void _startResumeCountdown() {
    if (_game.playState != GamePlayState.paused) return;
    _cancelResumeTimer();
    int remaining = 3;
    _game.beginResumeCountdown(remaining);
    _resumeTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      remaining--;
      if (remaining >= 1) {
        _game.updateResumeCountdown(remaining);
      } else {
        timer.cancel();
        _resumeTimer = null;
        _game.finishResumeCountdown();
      }
    });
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
        state == AppLifecycleState.inactive) {
      _pauseGameCleanly();
    }
  }

  @override
  void dispose() {
    _cancelResumeTimer();
    WidgetsBinding.instance.removeObserver(this);
    widget.audioService.playBgm(BgmTrack.menu);
    super.dispose();
  }

  void _goToNextStage() {
    if (_currentStage >= 6) {
      Navigator.of(context).pop();
      return;
    }
    _cancelResumeTimer();
    setState(() {
      _activeDragPointerId = null;
      _currentStage++;
      _game = _buildGame(_currentStage);
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_game.playState == GamePlayState.playing ||
            _game.playState == GamePlayState.resuming) {
          _pauseGameCleanly();
        } else {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF060913),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final viewportW = constraints.maxWidth > 0 ? constraints.maxWidth : 360.0;
            final viewportH = constraints.maxHeight > 0 ? constraints.maxHeight : 640.0;
            // Escala uniforme coincidente con CameraComponent.withFixedResolution(360, 640)
            final scaleX = viewportW / ArenaConstants.width;
            final scaleY = viewportH / ArenaConstants.height;
            final renderScale = scaleX < scaleY ? scaleX : scaleY;

            return Stack(
              fit: StackFit.expand,
              children: [
                // Capa de arrastre relativo por pointerId (permite multitouch con botones)
                Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) {
                    if (_game.playState != GamePlayState.playing) return;
                    if (_activeDragPointerId == null) {
                      _activeDragPointerId = event.pointer;
                      _game.setArenaTouching(true);
                    }
                  },
                  onPointerMove: (event) {
                    if (event.pointer != _activeDragPointerId) return;
                    if (renderScale <= 0) return;
                    _game.applyRelativeScreenDrag(
                      event.delta.dx / renderScale,
                      event.delta.dy / renderScale,
                    );
                  },
                  onPointerUp: (event) {
                    if (event.pointer == _activeDragPointerId) {
                      _activeDragPointerId = null;
                      _game.setArenaTouching(false);
                    }
                  },
                  onPointerCancel: (event) {
                    if (event.pointer == _activeDragPointerId) {
                      _activeDragPointerId = null;
                      _game.setArenaTouching(false);
                    }
                  },
                  child: GameWidget<HypergridGame>(
                    key: ValueKey('stage_$_currentStage'),
                    game: _game,
                  ),
                ),

                // HUD superior + botones dedicados FOCUS, BOMB y Pausa Opción A
                GameHudOverlay(
                  hudNotifier: _game.hudNotifier,
                  onPause: _pauseGameCleanly,
                  onToggleFocus: _game.toggleFocus,
                  onTriggerBomb: _game.triggerBomb,
                ),

                // Overlays modales (Pausa con ajustes rápidos / Victoria / Game Over)
                ValueListenableBuilder<HudSnapshot>(
                  valueListenable: _game.hudNotifier,
                  builder: (context, hud, _) {
                    return GameModalOverlay(
                      hud: hud,
                      settings: widget.storageService.data.settings,
                      onSettingsChanged: _updateQuickSettings,
                      onResume: _startResumeCountdown,
                      onRestart: () {
                        _cancelResumeTimer();
                        _activeDragPointerId = null;
                        _game.restartStage();
                      },
                      onNextStage: _goToNextStage,
                      onExitToMenu: () {
                        _cancelResumeTimer();
                        Navigator.of(context).pop();
                      },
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
