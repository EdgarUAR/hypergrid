import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Utilidades DSP para síntesis de SFX (44.1 kHz) y BGM estilo Touhou (22.05 kHz) (MNT-19).
const int sfxSampleRate = 44100;
const int bgmSampleRate = 22050;

double midiToHz(num midi) => 440.0 * math.pow(2.0, (midi - 69.0) / 12.0);

/// Ruido pseudoaleatorio determinista en rango [-1, 1].
class DeterministicNoise {
  DeterministicNoise([int seed = 1337]) : _rng = math.Random(seed);
  final math.Random _rng;

  double next() => _rng.nextDouble() * 2.0 - 1.0;
}

/// Filtro digital Biquad (Direct Form I) para paso-bajo, paso-alto y paso-banda.
class BiquadFilter {
  BiquadFilter._(this._b0, this._b1, this._b2, this._a1, this._a2);

  double _b0;
  double _b1;
  double _b2;
  double _a1;
  double _a2;

  double _x1 = 0.0;
  double _x2 = 0.0;
  double _y1 = 0.0;
  double _y2 = 0.0;

  factory BiquadFilter.lowPass({
    required double sampleRate,
    required double cutoffHz,
    double q = 0.707,
  }) {
    final f = BiquadFilter._(1, 0, 0, 0, 0);
    f.setLowPass(sampleRate: sampleRate, cutoffHz: cutoffHz, q: q);
    return f;
  }

  factory BiquadFilter.highPass({
    required double sampleRate,
    required double cutoffHz,
    double q = 0.707,
  }) {
    final f = BiquadFilter._(1, 0, 0, 0, 0);
    f.setHighPass(sampleRate: sampleRate, cutoffHz: cutoffHz, q: q);
    return f;
  }

  factory BiquadFilter.bandPass({
    required double sampleRate,
    required double centerHz,
    double q = 1.4,
  }) {
    final f = BiquadFilter._(1, 0, 0, 0, 0);
    f.setBandPass(sampleRate: sampleRate, centerHz: centerHz, q: q);
    return f;
  }

  void setLowPass({
    required double sampleRate,
    required double cutoffHz,
    double q = 0.707,
  }) {
    final safeFc = cutoffHz.clamp(20.0, sampleRate * 0.44);
    final w0 = 2.0 * math.pi * safeFc / sampleRate;
    final cosW0 = math.cos(w0);
    final alpha = math.sin(w0) / (2.0 * q.clamp(0.25, 12.0));
    final a0 = 1.0 + alpha;
    _b0 = ((1.0 - cosW0) * 0.5) / a0;
    _b1 = (1.0 - cosW0) / a0;
    _b2 = ((1.0 - cosW0) * 0.5) / a0;
    _a1 = (-2.0 * cosW0) / a0;
    _a2 = (1.0 - alpha) / a0;
  }

  void setHighPass({
    required double sampleRate,
    required double cutoffHz,
    double q = 0.707,
  }) {
    final safeFc = cutoffHz.clamp(20.0, sampleRate * 0.44);
    final w0 = 2.0 * math.pi * safeFc / sampleRate;
    final cosW0 = math.cos(w0);
    final alpha = math.sin(w0) / (2.0 * q.clamp(0.25, 12.0));
    final a0 = 1.0 + alpha;
    _b0 = ((1.0 + cosW0) * 0.5) / a0;
    _b1 = -(1.0 + cosW0) / a0;
    _b2 = ((1.0 + cosW0) * 0.5) / a0;
    _a1 = (-2.0 * cosW0) / a0;
    _a2 = (1.0 - alpha) / a0;
  }

  void setBandPass({
    required double sampleRate,
    required double centerHz,
    double q = 1.4,
  }) {
    final safeFc = centerHz.clamp(20.0, sampleRate * 0.44);
    final w0 = 2.0 * math.pi * safeFc / sampleRate;
    final cosW0 = math.cos(w0);
    final alpha = math.sin(w0) / (2.0 * q.clamp(0.25, 12.0));
    final a0 = 1.0 + alpha;
    _b0 = alpha / a0;
    _b1 = 0.0;
    _b2 = -alpha / a0;
    _a1 = (-2.0 * cosW0) / a0;
    _a2 = (1.0 - alpha) / a0;
  }

  double process(double x) {
    final y = _b0 * x + _b1 * _x1 + _b2 * _x2 - _a1 * _y1 - _a2 * _y2;
    _x2 = _x1;
    _x1 = x;
    _y2 = _y1;
    _y1 = y;
    return y;
  }
}

/// Envolvente ADSR parametrizable con curva suave de entrada/salida.
double adsrEnvelope({
  required double timeSec,
  required double totalDurationSec,
  double attackSec = 0.004,
  double decaySec = 0.04,
  double sustainLevel = 0.55,
  double releaseSec = 0.02,
}) {
  if (timeSec < 0 || timeSec > totalDurationSec) return 0.0;
  final sustainEnd = math.max(attackSec + decaySec, totalDurationSec - releaseSec);

  if (timeSec < attackSec && attackSec > 0) {
    return (timeSec / attackSec).clamp(0.0, 1.0);
  }
  if (timeSec < attackSec + decaySec && decaySec > 0) {
    final d = ((timeSec - attackSec) / decaySec).clamp(0.0, 1.0);
    return 1.0 - (1.0 - sustainLevel) * d;
  }
  if (timeSec < sustainEnd) {
    return sustainLevel;
  }
  if (releaseSec > 0) {
    final r = ((timeSec - sustainEnd) / releaseSec).clamp(0.0, 1.0);
    return sustainLevel * (1.0 - r);
  }
  return 0.0;
}

double _polyBlep(double t, double dt) {
  if (dt <= 0) return 0.0;
  if (t < dt) {
    final x = t / dt;
    return x + x - x * x - 1.0;
  }
  if (t > 1.0 - dt) {
    final x = (t - 1.0) / dt;
    return x * x + x + x + 1.0;
  }
  return 0.0;
}

/// Diente de sierra suavizado (PolyBLEP) sin aliasing duro.
double polyBlepSaw(double phase, double freqHz, double sampleRate) {
  final t = phase - phase.floor();
  final dt = (freqHz / sampleRate).clamp(0.0001, 0.45);
  return (2.0 * t - 1.0) - _polyBlep(t, dt);
}

/// Onda cuadrada suavizada (PolyBLEP) con duty cycle ajustable.
double polyBlepSquare(
  double phase,
  double freqHz,
  double sampleRate, {
  double duty = 0.5,
}) {
  final t = phase - phase.floor();
  final dt = (freqHz / sampleRate).clamp(0.0001, 0.45);
  var val = t < duty ? 1.0 : -1.0;
  val += _polyBlep(t, dt);
  val -= _polyBlep((t + 1.0 - duty) % 1.0, dt);
  return val;
}

double oscTriangle(double phase) {
  final p = phase - phase.floor();
  return 4.0 * (p - 0.5).abs() - 1.0;
}

double oscSine(double phase) {
  final p = phase - phase.floor();
  return math.sin(p * math.pi * 2.0);
}

/// Aplica retardo de eco corto in-place sobre un búfer mono.
void applyShortEcho(
  Float64List buffer, {
  required int sampleRate,
  double delaySec = 0.085,
  double feedback = 0.36,
  double wetMix = 0.34,
}) {
  final delaySamples = (delaySec * sampleRate).round();
  if (delaySamples <= 0 || delaySamples >= buffer.length) return;
  for (int i = delaySamples; i < buffer.length; i++) {
    final echoed = buffer[i - delaySamples] * feedback;
    buffer[i] = (buffer[i] * (1.0 - wetMix * 0.25) + echoed * wetMix)
        .clamp(-0.98, 0.98);
  }
}

/// Escribe un archivo WAV PCM 16-bit mono a [sampleRate].
void writeWav(
  String path,
  Float64List samples, {
  required int sampleRate,
}) {
  final file = File(path);
  if (!file.parent.existsSync()) {
    file.parent.createSync(recursive: true);
  }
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
  bytes.setUint16(20, 1, Endian.little); // PCM lineal
  bytes.setUint16(22, 1, Endian.little); // mono
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  writeAscii(36, 'data');
  bytes.setUint32(40, dataBytes, Endian.little);

  for (int i = 0; i < samples.length; i++) {
    final pcm = (samples[i] * 32767.0).round().clamp(-32768, 32767);
    bytes.setInt16(44 + i * 2, pcm, Endian.little);
  }

  file.writeAsBytesSync(bytes.buffer.asUint8List());
}
