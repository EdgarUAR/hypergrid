import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import '../domain/models/save_data.dart';

/// Pistas musicales disponibles en `assets/audio/` (menú, 6 escenarios temáticos y 6 jefes).
enum BgmTrack {
  menu('audio/bgm_menu.wav'),
  stage1('audio/bgm_stage_1.wav'),
  stage2('audio/bgm_stage_2.wav'),
  stage3('audio/bgm_stage_3.wav'),
  stage4('audio/bgm_stage_4.wav'),
  stage5('audio/bgm_stage_5.wav'),
  stage6('audio/bgm_stage_6.wav'),
  boss1('audio/bgm_boss_1.wav'),
  boss2('audio/bgm_boss_2.wav'),
  boss3('audio/bgm_boss_3.wav'),
  boss4('audio/bgm_boss_4.wav'),
  boss5('audio/bgm_boss_5.wav'),
  boss6('audio/bgm_boss_6.wav');

  const BgmTrack(this.assetPath);
  final String assetPath;

  /// Devuelve el soundtrack temático asignado a las oleadas del escenario [stageNumber].
  static BgmTrack forStage(int stageNumber) {
    return switch (stageNumber.clamp(1, 6)) {
      1 => BgmTrack.stage1,
      2 => BgmTrack.stage2,
      3 => BgmTrack.stage3,
      4 => BgmTrack.stage4,
      5 => BgmTrack.stage5,
      _ => BgmTrack.stage6,
    };
  }

  /// Devuelve el soundtrack independiente asignado al jefe del escenario [stageNumber].
  static BgmTrack forBossStage(int stageNumber) {
    return switch (stageNumber.clamp(1, 6)) {
      1 => BgmTrack.boss1,
      2 => BgmTrack.boss2,
      3 => BgmTrack.boss3,
      4 => BgmTrack.boss4,
      5 => BgmTrack.boss5,
      _ => BgmTrack.boss6,
    };
  }
}

/// Efectos de sonido de combate con cooldown calibrado para Android (RF-18, RNF-07, MNT-19).
enum SfxEffect {
  shot('audio/sfx_shot.wav', cooldownMs: 95),
  hit('audio/sfx_hit.wav', cooldownMs: 80),
  graze('audio/sfx_graze.wav', cooldownMs: 65),
  enemyDeath('audio/sfx_enemy_death.wav', cooldownMs: 95),
  powerup('audio/sfx_powerup.wav', cooldownMs: 80),
  bomb('audio/sfx_bomb.wav', cooldownMs: 160),
  playerHit('audio/sfx_player_hit.wav', cooldownMs: 160),
  spell('audio/sfx_spell.wav', cooldownMs: 180),
  phaseClear('audio/sfx_phase_clear.wav', cooldownMs: 180),
  victory('audio/sfx_victory.wav', cooldownMs: 250);

  const SfxEffect(this.assetPath, {required this.cooldownMs});
  final String assetPath;
  final int cooldownMs;
}

/// Servicio de audio local optimizado para Android:
/// - BGM en bucle con `AndroidAudioFocus.gain` y respaldo `onPlayerComplete` (BUG-03).
/// - SFX pre-cargados en `PlayerMode.lowLatency` (`SoundPool`) con `AndroidAudioFocus.none`
///   para no robar foco al soundtrack ni re-decodificar WAV en combate (BUG-02/BUG-03).
class AudioService {
  AudioService({this.enabled = true});

  final bool enabled;
  AudioPlayer? _bgmPlayer;
  StreamSubscription<void>? _bgmCompleteSub;
  final Map<SfxEffect, AudioPlayer> _sfxPlayers = {};

  double _musicVolume = SettingsData.defaultMusicVolume;
  double _sfxVolume = SettingsData.defaultSfxVolume;
  BgmTrack? _currentTrack;
  bool _bgmShouldPlay = false;
  bool _appInBackground = false;
  final Map<SfxEffect, int> _lastPlayedMs = {};
  bool _initialized = false;

  bool get isAppInBackground => _appInBackground;
  bool get isBgmActiveIntent => _bgmShouldPlay;

  static final AudioContext _bgmContext = AudioContext(
    android: const AudioContextAndroid(
      usageType: AndroidUsageType.game,
      contentType: AndroidContentType.music,
      audioFocus: AndroidAudioFocus.gain,
    ),
  );

  static final AudioContext _sfxContext = AudioContext(
    android: const AudioContextAndroid(
      usageType: AndroidUsageType.game,
      contentType: AndroidContentType.sonification,
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  Future<void> init(SettingsData settings) async {
    _musicVolume = settings.musicVolume;
    _sfxVolume = settings.sfxVolume;
    if (!enabled || _initialized) return;

    try {
      await AudioCache.instance.load(BgmTrack.menu.assetPath);
      preloadBgm(BgmTrack.stage1);

      final bgm = AudioPlayer(playerId: 'hypergrid_bgm');
      await bgm.setAudioContext(_bgmContext);
      await bgm.setReleaseMode(ReleaseMode.loop);
      await bgm.setVolume(_musicVolume);

      _bgmCompleteSub = bgm.onPlayerComplete.listen((_) {
        final track = _currentTrack;
        if (!_appInBackground &&
            _bgmShouldPlay &&
            track != null &&
            _musicVolume > 0.001) {
          bgm
              .play(AssetSource(track.assetPath), volume: _musicVolume)
              .catchError((_) {});
        }
      });
      _bgmPlayer = bgm;

      for (final effect in SfxEffect.values) {
        final p = AudioPlayer(playerId: 'hypergrid_sfx_${effect.name}');
        await p.setAudioContext(_sfxContext);
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setSource(AssetSource(effect.assetPath));
        await p.setVolume(_sfxVolume);
        _sfxPlayers[effect] = p;
      }

      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  /// Pre-carga una pista BGM en segundo plano sin bloquear el hilo principal.
  void preloadBgm(BgmTrack track) {
    if (!enabled) return;
    unawaited(
      AudioCache.instance
          .load(track.assetPath)
          .catchError((_) => Uri()),
    );
  }

  Future<void> applySettings(SettingsData settings) async {
    _musicVolume = settings.musicVolume;
    _sfxVolume = settings.sfxVolume;
    if (!enabled || !_initialized) return;

    try {
      await _bgmPlayer?.setVolume(_musicVolume);
      if (_musicVolume <= 0.001 || _appInBackground) {
        await _bgmPlayer?.pause();
      } else if (_bgmShouldPlay && _currentTrack != null) {
        if (_bgmPlayer?.state == PlayerState.paused) {
          await _bgmPlayer?.resume();
        } else if (_bgmPlayer?.state != PlayerState.playing) {
          await _bgmPlayer?.play(
            AssetSource(_currentTrack!.assetPath),
            volume: _musicVolume,
          );
        }
      }

      for (final p in _sfxPlayers.values) {
        await p.setVolume(_sfxVolume);
      }
    } catch (_) {}
  }

  Future<void> playBgm(BgmTrack track) async {
    final sameTrack = _currentTrack == track;
    _currentTrack = track;
    _bgmShouldPlay = true;
    if (!enabled || !_initialized || _appInBackground) return;

    try {
      if (_musicVolume <= 0.001) {
        await _bgmPlayer?.pause();
        return;
      }
      if (sameTrack && _bgmPlayer?.state == PlayerState.playing) {
        return;
      }
      await _bgmPlayer?.stop();
      await _bgmPlayer?.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer?.play(
        AssetSource(track.assetPath),
        volume: _musicVolume,
      );
    } catch (_) {}
  }

  Future<void> pauseBgm() async {
    _bgmShouldPlay = false;
    if (!enabled || !_initialized) return;
    try {
      await _bgmPlayer?.pause();
    } catch (_) {}
  }

  Future<void> resumeBgm() async {
    _bgmShouldPlay = true;
    if (!enabled ||
        !_initialized ||
        _appInBackground ||
        _musicVolume <= 0.001) {
      return;
    }
    try {
      if (_bgmPlayer?.state == PlayerState.paused) {
        await _bgmPlayer?.resume();
      } else if (_currentTrack != null &&
          _bgmPlayer?.state != PlayerState.playing) {
        await _bgmPlayer?.play(
          AssetSource(_currentTrack!.assetPath),
          volume: _musicVolume,
        );
      }
    } catch (_) {}
  }

  /// Pausa o reanuda automáticamente la música al cambiar entre primer y segundo plano (MNT-10).
  Future<void> setAppInBackground(bool inBackground) async {
    _appInBackground = inBackground;
    if (!enabled || !_initialized) return;

    try {
      if (inBackground) {
        await _bgmPlayer?.pause();
      } else if (_bgmShouldPlay &&
          _currentTrack != null &&
          _musicVolume > 0.001) {
        if (_bgmPlayer?.state == PlayerState.paused) {
          await _bgmPlayer?.resume();
        } else if (_bgmPlayer?.state != PlayerState.playing) {
          await _bgmPlayer?.setReleaseMode(ReleaseMode.loop);
          await _bgmPlayer?.play(
            AssetSource(_currentTrack!.assetPath),
            volume: _musicVolume,
          );
        }
      }
    } catch (_) {}
  }

  /// Detiene por completo la pista actual al pulsar SALIR en Android (MNT-10).
  Future<void> stopBgmForExit() async {
    _appInBackground = true;
    if (!enabled || !_initialized) return;
    try {
      await _bgmPlayer?.stop();
    } catch (_) {}
  }

  void playSfx(SfxEffect effect) {
    if (!enabled || !_initialized || _appInBackground || _sfxVolume <= 0.001) {
      return;
    }
    final player = _sfxPlayers[effect];
    if (player == null) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    final last = _lastPlayedMs[effect] ?? 0;
    if (now - last < effect.cooldownMs) return;
    _lastPlayedMs[effect] = now;

    player.stop().then((_) => player.resume()).catchError((_) {});
  }

  Future<void> dispose() async {
    _bgmShouldPlay = false;
    await _bgmCompleteSub?.cancel();
    _bgmCompleteSub = null;
    try {
      await _bgmPlayer?.dispose();
      for (final p in _sfxPlayers.values) {
        await p.dispose();
      }
    } catch (_) {}
    _sfxPlayers.clear();
    _initialized = false;
  }
}
