import 'package:audioplayers/audioplayers.dart';

import '../domain/models/save_data.dart';

/// Pistas musicales disponibles en `assets/audio/`.
enum BgmTrack {
  menu('audio/bgm_menu.wav'),
  stage('audio/bgm_stage.wav'),
  boss('audio/bgm_boss.wav'),
  finalBoss('audio/bgm_final_boss.wav');

  const BgmTrack(this.assetPath);
  final String assetPath;
}

/// Efectos de sonido de combate (RF-18, RNF-07).
enum SfxEffect {
  shot('audio/sfx_shot.wav', cooldownMs: 55),
  hit('audio/sfx_hit.wav', cooldownMs: 45),
  graze('audio/sfx_graze.wav', cooldownMs: 40),
  bomb('audio/sfx_bomb.wav', cooldownMs: 120),
  playerHit('audio/sfx_player_hit.wav', cooldownMs: 120),
  spell('audio/sfx_spell.wav', cooldownMs: 150),
  phaseClear('audio/sfx_phase_clear.wav', cooldownMs: 150),
  victory('audio/sfx_victory.wav', cooldownMs: 250);

  const SfxEffect(this.assetPath, {required this.cooldownMs});
  final String assetPath;
  final int cooldownMs;
}

/// Servicio de audio local con limitación de frecuencia por SFX (RF-18, RNF-07).
class AudioService {
  AudioService({this.enabled = true});

  final bool enabled;
  AudioPlayer? _bgmPlayer;
  final List<AudioPlayer> _sfxPool = [];
  int _sfxCursor = 0;

  double _musicVolume = SettingsData.defaultMusicVolume;
  double _sfxVolume = SettingsData.defaultSfxVolume;
  BgmTrack? _currentTrack;
  final Map<SfxEffect, int> _lastPlayedMs = {};
  bool _initialized = false;

  Future<void> init(SettingsData settings) async {
    _musicVolume = settings.musicVolume;
    _sfxVolume = settings.sfxVolume;
    if (!enabled || _initialized) return;

    try {
      _bgmPlayer = AudioPlayer(playerId: 'hypergrid_bgm');
      await _bgmPlayer!.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer!.setVolume(_musicVolume);

      for (int i = 0; i < 6; i++) {
        final p = AudioPlayer(playerId: 'hypergrid_sfx_$i');
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(ReleaseMode.stop);
        _sfxPool.add(p);
      }
      _initialized = true;
    } catch (_) {
      // En entornos de prueba sin canal nativo de audio, degradar silenciosamente.
      _initialized = false;
    }
  }

  Future<void> applySettings(SettingsData settings) async {
    _musicVolume = settings.musicVolume;
    _sfxVolume = settings.sfxVolume;
    if (!enabled || !_initialized) return;
    try {
      await _bgmPlayer?.setVolume(_musicVolume);
      if (_musicVolume <= 0.001) {
        await _bgmPlayer?.pause();
      } else if (_currentTrack != null) {
        await _bgmPlayer?.resume();
      }
    } catch (_) {}
  }

  Future<void> playBgm(BgmTrack track) async {
    if (_currentTrack == track) return;
    _currentTrack = track;
    if (!enabled || !_initialized) return;
    try {
      await _bgmPlayer?.stop();
      if (_musicVolume <= 0.001) return;
      await _bgmPlayer?.setVolume(_musicVolume);
      await _bgmPlayer?.play(AssetSource(track.assetPath));
    } catch (_) {}
  }

  Future<void> pauseBgm() async {
    if (!enabled || !_initialized) return;
    try {
      await _bgmPlayer?.pause();
    } catch (_) {}
  }

  Future<void> resumeBgm() async {
    if (!enabled || !_initialized || _musicVolume <= 0.001) return;
    try {
      await _bgmPlayer?.resume();
    } catch (_) {}
  }

  void playSfx(SfxEffect effect) {
    if (!enabled || !_initialized || _sfxVolume <= 0.001 || _sfxPool.isEmpty) {
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final last = _lastPlayedMs[effect] ?? 0;
    if (now - last < effect.cooldownMs) return;
    _lastPlayedMs[effect] = now;

    final player = _sfxPool[_sfxCursor];
    _sfxCursor = (_sfxCursor + 1) % _sfxPool.length;
    player
        .play(AssetSource(effect.assetPath), volume: _sfxVolume)
        .catchError((_) {});
  }

  Future<void> dispose() async {
    try {
      await _bgmPlayer?.dispose();
      for (final p in _sfxPool) {
        await p.dispose();
      }
    } catch (_) {}
    _sfxPool.clear();
    _initialized = false;
  }
}
