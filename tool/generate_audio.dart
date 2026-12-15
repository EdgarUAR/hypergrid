import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Generador reproducible de SFX y música synthwave/chiptune local (P-05).
/// Produce archivos WAV PCM 16-bit mono 22050 Hz en `assets/audio/`.
void main() {
  final outDir = Directory('assets/audio');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  // SFX cortos de combate
  _writeWav(
    'assets/audio/sfx_shot.wav',
    _synthSweep(
      durationSec: 0.055,
      fStart: 1280,
      fEnd: 520,
      amp: 0.22,
      waveform: _Wave.square,
    ),
  );
  _writeWav(
    'assets/audio/sfx_hit.wav',
    _synthSweep(
      durationSec: 0.075,
      fStart: 420,
      fEnd: 150,
      amp: 0.28,
      waveform: _Wave.triangle,
      noiseMix: 0.25,
    ),
  );
  _writeWav(
    'assets/audio/sfx_graze.wav',
    _synthSweep(
      durationSec: 0.045,
      fStart: 1900,
      fEnd: 2650,
      amp: 0.24,
      waveform: _Wave.sine,
    ),
  );
  _writeWav(
    'assets/audio/sfx_bomb.wav',
    _synthBomb(durationSec: 0.75),
  );
  _writeWav(
    'assets/audio/sfx_player_hit.wav',
    _synthSweep(
      durationSec: 0.35,
      fStart: 360,
      fEnd: 62,
      amp: 0.55,
      waveform: _Wave.saw,
      noiseMix: 0.40,
    ),
  );
  _writeWav(
    'assets/audio/sfx_spell.wav',
    _synthArp([523.25, 659.25, 783.99, 1046.5, 1318.5], noteSec: 0.075, amp: 0.36),
  );
  _writeWav(
    'assets/audio/sfx_phase_clear.wav',
    _synthArp([440.0, 554.37, 659.25, 880.0], noteSec: 0.085, amp: 0.38),
  );
  _writeWav(
    'assets/audio/sfx_victory.wav',
    _synthArp(
      [523.25, 659.25, 783.99, 1046.5, 987.77, 1046.5, 1318.5],
      noteSec: 0.10,
      amp: 0.40,
    ),
  );

  // Pistas musicales en bucle (8 s exactos por compás para loop limpio)
  _writeWav(
    'assets/audio/bgm_menu.wav',
    _synthLoop(
      bpm: 120,
      bars: 4,
      bassMidi: [45, 45, 48, 48, 43, 43, 41, 43],
      leadMidi: [
        69, 72, 76, 72, 74, 72, 69, 67,
        69, 72, 76, 79, 76, 74, 72, 71,
        67, 71, 74, 71, 72, 71, 67, 64,
        65, 69, 72, 76, 74, 72, 71, 67,
      ],
      leadWave: _Wave.triangle,
      energy: 0.24,
    ),
  );
  _writeWav(
    'assets/audio/bgm_stage.wav',
    _synthLoop(
      bpm: 140,
      bars: 4,
      bassMidi: [40, 40, 43, 43, 45, 45, 47, 43],
      leadMidi: [
        64, 67, 71, 76, 74, 71, 67, 71,
        67, 71, 74, 79, 76, 74, 71, 67,
        69, 72, 76, 81, 79, 76, 72, 69,
        71, 74, 78, 83, 79, 76, 74, 71,
      ],
      leadWave: _Wave.square,
      energy: 0.26,
    ),
  );
  _writeWav(
    'assets/audio/bgm_boss.wav',
    _synthLoop(
      bpm: 156,
      bars: 4,
      bassMidi: [38, 38, 41, 41, 43, 43, 45, 40],
      leadMidi: [
        62, 69, 74, 73, 74, 77, 76, 74,
        65, 72, 77, 76, 77, 81, 79, 77,
        67, 74, 79, 77, 79, 82, 81, 79,
        69, 73, 76, 81, 79, 76, 73, 69,
      ],
      leadWave: _Wave.saw,
      energy: 0.28,
    ),
  );
  _writeWav(
    'assets/audio/bgm_final_boss.wav',
    _synthLoop(
      bpm: 168,
      bars: 4,
      bassMidi: [36, 39, 41, 43, 36, 44, 43, 41],
      leadMidi: [
        72, 75, 79, 84, 83, 79, 75, 79,
        74, 77, 80, 86, 84, 80, 77, 74,
        75, 79, 82, 87, 86, 82, 79, 75,
        79, 83, 86, 91, 87, 84, 83, 79,
      ],
      leadWave: _Wave.saw,
      energy: 0.30,
    ),
  );

  stdout.writeln('Audio sintetizado generado en assets/audio/.');
}

const int _sampleRate = 22050;

enum _Wave { sine, square, triangle, saw }

double _osc(_Wave w, double phase) {
  final p = phase - phase.floor();
  return switch (w) {
    _Wave.sine => math.sin(p * math.pi * 2),
    _Wave.square => p < 0.5 ? 1.0 : -1.0,
    _Wave.triangle => 4.0 * (p - 0.5).abs() - 1.0,
    _Wave.saw => 2.0 * p - 1.0,
  };
}

double _midiToHz(int midi) => 440.0 * math.pow(2.0, (midi - 69) / 12.0);

Float64List _synthSweep({
  required double durationSec,
  required double fStart,
  required double fEnd,
  required double amp,
  required _Wave waveform,
  double noiseMix = 0.0,
}) {
  final count = (_sampleRate * durationSec).round();
  final samples = Float64List(count);
  final rng = math.Random(42);
  double phase = 0;

  for (int i = 0; i < count; i++) {
    final t = i / count;
    final freq = fStart + (fEnd - fStart) * t;
    phase += freq / _sampleRate;
    final env = (1.0 - t) * (t < 0.05 ? t / 0.05 : 1.0);
    final tone = _osc(waveform, phase);
    final noise = (rng.nextDouble() * 2 - 1) * noiseMix;
    samples[i] = ((tone * (1 - noiseMix) + noise) * amp * env).clamp(-1.0, 1.0);
  }
  return samples;
}

Float64List _synthBomb({required double durationSec}) {
  final count = (_sampleRate * durationSec).round();
  final samples = Float64List(count);
  final rng = math.Random(1337);
  double pLow = 0;
  double pHigh = 0;

  for (int i = 0; i < count; i++) {
    final t = i / count;
    final fLow = 180.0 * math.pow(0.25, t);
    final fHigh = 640.0 + 920.0 * math.sin(t * math.pi);
    pLow += fLow / _sampleRate;
    pHigh += fHigh / _sampleRate;
    final env = math.pow(1.0 - t, 1.35).toDouble();
    final val = _osc(_Wave.saw, pLow) * 0.45 +
        _osc(_Wave.sine, pHigh) * 0.25 +
        (rng.nextDouble() * 2 - 1) * 0.30 * (1.0 - t);
    samples[i] = (val * 0.55 * env).clamp(-1.0, 1.0);
  }
  return samples;
}

Float64List _synthArp(
  List<double> freqs, {
  required double noteSec,
  required double amp,
}) {
  final perNote = (_sampleRate * noteSec).round();
  final samples = Float64List(perNote * freqs.length);
  for (int n = 0; n < freqs.length; n++) {
    double phase = 0;
    for (int i = 0; i < perNote; i++) {
      final t = i / perNote;
      phase += freqs[n] / _sampleRate;
      final env = (1.0 - t * 0.75) * (t < 0.06 ? t / 0.06 : 1.0);
      final s = (_osc(_Wave.square, phase) * 0.6 +
              _osc(_Wave.triangle, phase * 2) * 0.4) *
          amp *
          env;
      samples[n * perNote + i] = s.clamp(-1.0, 1.0);
    }
  }
  return samples;
}

Float64List _synthLoop({
  required double bpm,
  required int bars,
  required List<int> bassMidi,
  required List<int> leadMidi,
  required _Wave leadWave,
  required double energy,
}) {
  final beatsTotal = bars * 4;
  final totalSec = beatsTotal * (60.0 / bpm);
  final totalSamples = (_sampleRate * totalSec).round();
  final samples = Float64List(totalSamples);
  final rng = math.Random(7);

  double leadPhase = 0;
  double bassPhase = 0;
  double subPhase = 0;

  for (int i = 0; i < totalSamples; i++) {
    final tSec = i / _sampleRate;
    final beatPos = tSec * (bpm / 60.0);
    final step16 = (beatPos * 2).floor();
    final stepFrac = (beatPos * 2) - step16;
    final bassIdx = (beatPos / 2).floor() % bassMidi.length;
    final leadIdx = step16 % leadMidi.length;

    final leadHz = _midiToHz(leadMidi[leadIdx]);
    final bassHz = _midiToHz(bassMidi[bassIdx]);

    leadPhase += leadHz / _sampleRate;
    bassPhase += bassHz / _sampleRate;
    subPhase += (bassHz * 0.5) / _sampleRate;

    final leadEnv = (1.0 - stepFrac * 0.7) * (stepFrac < 0.04 ? stepFrac / 0.04 : 1.0);
    final beatFrac = beatPos - beatPos.floor();
    final kickEnv = beatFrac < 0.16 ? math.pow(1.0 - beatFrac / 0.16, 2.0) : 0.0;
    final hatEnv = (stepFrac < 0.06 && step16.isOdd) ? (1.0 - stepFrac / 0.06) : 0.0;

    final lead = _osc(leadWave, leadPhase) * 0.34 * leadEnv;
    final bass = (_osc(_Wave.triangle, bassPhase) * 0.42 +
            _osc(_Wave.sine, subPhase) * 0.25) *
        (0.75 + 0.25 * (1.0 - beatFrac));
    final kick = math.sin((110 - 70 * beatFrac) * beatFrac * math.pi * 2) *
        0.40 *
        kickEnv;
    final hat = (rng.nextDouble() * 2 - 1) * 0.14 * hatEnv;

    samples[i] = ((lead + bass + kick + hat) * energy).clamp(-0.95, 0.95);
  }
  return samples;
}

void _writeWav(String path, Float64List samples) {
  final dataBytes = samples.length * 2;
  final bytes = ByteData(44 + dataBytes);

  void writeAscii(int offset, String s) {
    for (int i = 0; i < s.length; i++) {
      bytes.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  writeAscii(0, 'RIFF');
  bytes.setUint32(4, 36 + dataBytes, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little); // PCM
  bytes.setUint16(22, 1, Endian.little); // mono
  bytes.setUint32(24, _sampleRate, Endian.little);
  bytes.setUint32(28, _sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  writeAscii(36, 'data');
  bytes.setUint32(40, dataBytes, Endian.little);

  for (int i = 0; i < samples.length; i++) {
    final pcm = (samples[i] * 32767.0).round().clamp(-32768, 32767);
    bytes.setInt16(44 + i * 2, pcm, Endian.little);
  }

  File(path).writeAsBytesSync(bytes.buffer.asUint8List());
}
