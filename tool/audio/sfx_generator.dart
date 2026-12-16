import 'dart:math' as math;
import 'dart:typed_data';

import 'dsp_utils.dart';

/// Generador DSP de los 10 SFX estilo Touhou en 44.1 kHz, mono, 16-bit PCM (MNT-19).
///
/// Todos los efectos emplean envolventes ADSR cortas, barridos exponenciales de
/// frecuencia (pitch drop) y ruido blanco filtrado con filtros Biquad.
List<String> generateAllSfx({String outputDir = 'assets/audio'}) {
  final generated = <String>[];

  void emit(String filename, Float64List samples) {
    final path = '$outputDir/$filename';
    writeWav(path, samples, sampleRate: sfxSampleRate);
    generated.add(path);
  }

  // 1) sfx_shot.wav (< 0.06s): disparo ágil, agudo, sutil para no saturar
  emit('sfx_shot.wav', _synthPlayerShot());

  // 2) sfx_graze.wav (< 0.04s): chispazo metálico/cristalino ultra corto
  emit('sfx_graze.wav', _synthGrazeSpark());

  // 3) sfx_hit.wav: impacto seco y sutil contra enemigo/jefe
  emit('sfx_hit.wav', _synthEnemyHit());

  // 4) sfx_enemy_death.wav: explosión arcade filtrada con caída de tono grave
  emit('sfx_enemy_death.wav', _synthEnemyDeath());

  // 5) sfx_spell.wav: barrido dramático con eco corto y pulso brillante (Spell Card / alerta)
  emit('sfx_spell.wav', _synthSpellCard());

  // 6) sfx_bomb.wav: detonación de Spell Bomb con eco y onda resonante
  emit('sfx_bomb.wav', _synthBombBlast());

  // 7) sfx_player_hit.wav: clásico "pichuun" (golpe grave + caída rápida cristalina)
  emit('sfx_player_hit.wav', _synthPlayerPichuun());

  // 8) sfx_powerup.wav: arpegio ascendente corto de 3 notas rápidas
  emit('sfx_powerup.wav', _synthPowerUp());

  // 9) sfx_phase_clear.wav: ruptura luminosa de fase de jefe
  emit('sfx_phase_clear.wav', _synthPhaseClear());

  // 10) sfx_victory.wav: fanfarria barroca oriental de victoria
  emit('sfx_victory.wav', _synthVictory());

  return generated;
}

Float64List _synthPlayerShot() {
  const dur = 0.048; // < 0.06s
  final count = (sfxSampleRate * dur).round();
  final out = Float64List(count);
  final noise = DeterministicNoise(101);
  final bp = BiquadFilter.bandPass(
    sampleRate: sfxSampleRate.toDouble(),
    centerHz: 2100,
    q: 1.6,
  );
  double p1 = 0.0;
  double p2 = 0.0;

  for (int i = 0; i < count; i++) {
    final tSec = i / sfxSampleRate;
    final u = i / count;
    // Barrido exponencial rápido estilo disparo ofuda/aguja Touhou
    final f = 2250.0 * math.pow(0.34, u);
    p1 += f / sfxSampleRate;
    p2 += (f * 1.5) / sfxSampleRate;
    final env = adsrEnvelope(
      timeSec: tSec,
      totalDurationSec: dur,
      attackSec: 0.002,
      decaySec: 0.018,
      sustainLevel: 0.25,
      releaseSec: 0.022,
    );
    final raw = polyBlepSquare(p1, f, sfxSampleRate.toDouble(), duty: 0.28) * 0.65 +
        oscTriangle(p2) * 0.35 +
        bp.process(noise.next()) * 0.22;
    // Volumen bajo (~0.20) para no saturar con fuego automático rápido
    out[i] = (raw * env * 0.20).clamp(-0.95, 0.95);
  }
  return out;
}

Float64List _synthGrazeSpark() {
  const dur = 0.032; // < 0.04s
  final count = (sfxSampleRate * dur).round();
  final out = Float64List(count);
  final noise = DeterministicNoise(202);
  final hp = BiquadFilter.highPass(
    sampleRate: sfxSampleRate.toDouble(),
    cutoffHz: 3200,
    q: 1.2,
  );
  double pCarrier = 0.0;
  double pMod = 0.0;

  for (int i = 0; i < count; i++) {
    final tSec = i / sfxSampleRate;
    final u = i / count;
    final f = 2650.0 * math.pow(1.48, u);
    pCarrier += f / sfxSampleRate;
    pMod += (f * 2.71) / sfxSampleRate;
    final env = adsrEnvelope(
      timeSec: tSec,
      totalDurationSec: dur,
      attackSec: 0.001,
      decaySec: 0.012,
      sustainLevel: 0.22,
      releaseSec: 0.015,
    );
    // Chispazo metálico FM inarmónico + ruido agudo filtrado
    final fm = math.sin((pCarrier + oscSine(pMod) * 0.42) * math.pi * 2.0);
    final sparkNoise = hp.process(noise.next()) * 0.55;
    out[i] = ((fm * 0.65 + sparkNoise * 0.35) * env * 0.34).clamp(-0.95, 0.95);
  }
  return out;
}

Float64List _synthEnemyHit() {
  const dur = 0.052;
  final count = (sfxSampleRate * dur).round();
  final out = Float64List(count);
  final noise = DeterministicNoise(303);
  final bp = BiquadFilter.bandPass(
    sampleRate: sfxSampleRate.toDouble(),
    centerHz: 1150,
    q: 1.3,
  );
  double p = 0.0;

  for (int i = 0; i < count; i++) {
    final tSec = i / sfxSampleRate;
    final u = i / count;
    final f = 290.0 * math.pow(0.32, u);
    p += f / sfxSampleRate;
    final env = adsrEnvelope(
      timeSec: tSec,
      totalDurationSec: dur,
      attackSec: 0.002,
      decaySec: 0.022,
      sustainLevel: 0.18,
      releaseSec: 0.024,
    );
    final body = oscTriangle(p) * 0.62 + bp.process(noise.next()) * 0.48;
    out[i] = (body * env * 0.30).clamp(-0.95, 0.95);
  }
  return out;
}

Float64List _synthEnemyDeath() {
  const dur = 0.24;
  final count = (sfxSampleRate * dur).round();
  final out = Float64List(count);
  final noise = DeterministicNoise(404);
  final lp = BiquadFilter.lowPass(
    sampleRate: sfxSampleRate.toDouble(),
    cutoffHz: 2800,
    q: 1.4,
  );
  double pLow = 0.0;
  double pSub = 0.0;

  for (int i = 0; i < count; i++) {
    final tSec = i / sfxSampleRate;
    final u = i / count;
    final fBody = 235.0 * math.pow(0.18, u);
    pLow += fBody / sfxSampleRate;
    pSub += (fBody * 0.5) / sfxSampleRate;

    // Barrido del filtro paso-bajo hacia grave para explosión arcade orgánica
    if (i % 16 == 0) {
      lp.setLowPass(
        sampleRate: sfxSampleRate.toDouble(),
        cutoffHz: 3000.0 * math.pow(0.085, u),
        q: 1.6,
      );
    }

    final env = adsrEnvelope(
      timeSec: tSec,
      totalDurationSec: dur,
      attackSec: 0.003,
      decaySec: 0.09,
      sustainLevel: 0.35,
      releaseSec: 0.12,
    );
    final filteredNoise = lp.process(noise.next());
    final tone = polyBlepSaw(pLow, fBody, sfxSampleRate.toDouble()) * 0.38 +
        oscSine(pSub) * 0.35;
    out[i] = ((filteredNoise * 0.65 + tone * 0.45) * env * 0.52).clamp(-0.95, 0.95);
  }
  return out;
}

Float64List _synthSpellCard() {
  const dur = 0.68;
  final count = (sfxSampleRate * dur).round();
  final out = Float64List(count);
  final noise = DeterministicNoise(505);
  final bp = BiquadFilter.bandPass(
    sampleRate: sfxSampleRate.toDouble(),
    centerHz: 1800,
    q: 2.2,
  );
  double pSweep = 0.0;
  double pSpark = 0.0;
  double pFifth = 0.0;

  for (int i = 0; i < count; i++) {
    final tSec = i / sfxSampleRate;
    final u = i / count;
    // Barrido ascendente dramático + pulso cristalino
    final fSweep = 320.0 * math.pow(4.1, math.min(1.0, u * 1.15));
    final fPulse = 880.0 + math.sin(u * math.pi * 12.0) * 65.0;
    pSweep += fSweep / sfxSampleRate;
    pSpark += fPulse / sfxSampleRate;
    pFifth += (fPulse * 1.498) / sfxSampleRate;

    if (i % 16 == 0) {
      bp.setBandPass(
        sampleRate: sfxSampleRate.toDouble(),
        centerHz: 750.0 + 3200.0 * u,
        q: 2.0,
      );
    }

    final env = adsrEnvelope(
      timeSec: tSec,
      totalDurationSec: dur,
      attackSec: 0.015,
      decaySec: 0.16,
      sustainLevel: 0.48,
      releaseSec: 0.36,
    );
    final pulseGate = 0.65 + 0.35 * math.sin(tSec * 42.0).abs();
    final sweepTone = polyBlepSaw(pSweep, fSweep, sfxSampleRate.toDouble()) * 0.40;
    final brightChord =
        (oscTriangle(pSpark) * 0.34 + polyBlepSquare(pFifth, fPulse * 1.5, sfxSampleRate.toDouble()) * 0.22) *
            pulseGate;
    final shimmer = bp.process(noise.next()) * 0.32;
    out[i] = ((sweepTone + brightChord + shimmer) * env * 0.48).clamp(-0.95, 0.95);
  }

  applyShortEcho(
    out,
    sampleRate: sfxSampleRate,
    delaySec: 0.085,
    feedback: 0.42,
    wetMix: 0.40,
  );
  return out;
}

Float64List _synthBombBlast() {
  const dur = 0.82;
  final count = (sfxSampleRate * dur).round();
  final out = Float64List(count);
  final noise = DeterministicNoise(606);
  final lp = BiquadFilter.lowPass(
    sampleRate: sfxSampleRate.toDouble(),
    cutoffHz: 4200,
    q: 1.5,
  );
  double pSub = 0.0;
  double pBell = 0.0;

  for (int i = 0; i < count; i++) {
    final tSec = i / sfxSampleRate;
    final u = i / count;
    final fSub = 195.0 * math.pow(0.20, u);
    final fBell = 587.33 * math.pow(1.68, math.sin(u * math.pi));
    pSub += fSub / sfxSampleRate;
    pBell += fBell / sfxSampleRate;

    if (i % 16 == 0) {
      lp.setLowPass(
        sampleRate: sfxSampleRate.toDouble(),
        cutoffHz: 4200.0 * math.pow(0.10, u),
        q: 1.8,
      );
    }

    final env = adsrEnvelope(
      timeSec: tSec,
      totalDurationSec: dur,
      attackSec: 0.008,
      decaySec: 0.22,
      sustainLevel: 0.45,
      releaseSec: 0.45,
    );
    final sub = polyBlepSaw(pSub, fSub, sfxSampleRate.toDouble()) * 0.45 +
        oscSine(pSub * 0.5) * 0.35;
    final bell = oscTriangle(pBell) * 0.28 + oscSine(pBell * 2.0) * 0.14;
    final whoosh = lp.process(noise.next()) * 0.42;
    out[i] = ((sub + bell + whoosh) * env * 0.54).clamp(-0.95, 0.95);
  }

  applyShortEcho(
    out,
    sampleRate: sfxSampleRate,
    delaySec: 0.095,
    feedback: 0.40,
    wetMix: 0.36,
  );
  return out;
}

Float64List _synthPlayerPichuun() {
  const dur = 0.42;
  final count = (sfxSampleRate * dur).round();
  final out = Float64List(count);
  final noise = DeterministicNoise(707);
  final lp = BiquadFilter.lowPass(
    sampleRate: sfxSampleRate.toDouble(),
    cutoffHz: 3200,
    q: 1.2,
  );
  double pPunch = 0.0;
  double pWhistle = 0.0;

  for (int i = 0; i < count; i++) {
    final tSec = i / sfxSampleRate;
    final u = i / count;

    // 1) Impacto grave inicial (primeros 75 ms)
    final punchU = (tSec / 0.075).clamp(0.0, 1.0);
    final fPunch = 175.0 * math.pow(0.24, punchU);
    pPunch += fPunch / sfxSampleRate;
    final punchEnv = tSec < 0.075 ? (1.0 - punchU) * (1.0 - punchU * 0.4) : 0.0;

    // 2) Caída característica tipo "pichuun" de Touhou
    final pichuunU = ((tSec - 0.02) / (dur - 0.02)).clamp(0.0, 1.0);
    final fWhistle =
        1620.0 * math.pow(0.085, pichuunU) * (1.0 + 0.04 * math.sin(tSec * 90.0));
    pWhistle += fWhistle / sfxSampleRate;

    if (i % 16 == 0) {
      lp.setLowPass(
        sampleRate: sfxSampleRate.toDouble(),
        cutoffHz: 3600.0 * math.pow(0.11, u),
        q: 1.1,
      );
    }

    final whistleEnv = adsrEnvelope(
      timeSec: tSec,
      totalDurationSec: dur,
      attackSec: 0.008,
      decaySec: 0.14,
      sustainLevel: 0.35,
      releaseSec: 0.22,
    );

    final punchVal = oscSine(pPunch) * 0.65 * punchEnv;
    final whistleVal = (polyBlepSaw(pWhistle, fWhistle, sfxSampleRate.toDouble()) * 0.42 +
            oscTriangle(pWhistle * 2.0) * 0.34 +
            lp.process(noise.next()) * 0.22) *
        whistleEnv;
    out[i] = ((punchVal + whistleVal) * 0.56).clamp(-0.95, 0.95);
  }
  return out;
}

Float64List _synthPowerUp() {
  // Arpegio ascendente corto de 3 notas rápidas (A5 -> C#6 -> E6)
  const notes = [880.0, 1108.73, 1318.51];
  const noteDur = 0.055;
  final perNote = (sfxSampleRate * noteDur).round();
  final out = Float64List(perNote * notes.length);

  for (int n = 0; n < notes.length; n++) {
    double p = 0.0;
    final baseFreq = notes[n];
    for (int i = 0; i < perNote; i++) {
      final tSec = i / sfxSampleRate;
      final u = i / perNote;
      final f = baseFreq * (1.0 + 0.04 * (1.0 - u));
      p += f / sfxSampleRate;
      final env = adsrEnvelope(
        timeSec: tSec,
        totalDurationSec: noteDur,
        attackSec: 0.003,
        decaySec: 0.018,
        sustainLevel: 0.55,
        releaseSec: 0.022,
      );
      final s = polyBlepSquare(p, f, sfxSampleRate.toDouble(), duty: 0.35) * 0.45 +
          oscTriangle(p * 2.0) * 0.38 +
          oscSine(p) * 0.25;
      out[n * perNote + i] = (s * env * 0.34).clamp(-0.95, 0.95);
    }
  }
  return out;
}

Float64List _synthPhaseClear() {
  const notes = [587.33, 739.99, 880.0, 1174.66];
  const noteDur = 0.085;
  final perNote = (sfxSampleRate * noteDur).round();
  final out = Float64List(perNote * notes.length);

  for (int n = 0; n < notes.length; n++) {
    double p = 0.0;
    final f = notes[n];
    for (int i = 0; i < perNote; i++) {
      final tSec = i / sfxSampleRate;
      p += f / sfxSampleRate;
      final env = adsrEnvelope(
        timeSec: tSec,
        totalDurationSec: noteDur,
        attackSec: 0.004,
        decaySec: 0.026,
        sustainLevel: 0.50,
        releaseSec: 0.036,
      );
      final s = polyBlepSaw(p, f, sfxSampleRate.toDouble()) * 0.42 +
          oscTriangle(p * 2.0) * 0.40 +
          oscSine(p * 0.5) * 0.18;
      out[n * perNote + i] = (s * env * 0.38).clamp(-0.95, 0.95);
    }
  }
  applyShortEcho(
    out,
    sampleRate: sfxSampleRate,
    delaySec: 0.06,
    feedback: 0.30,
    wetMix: 0.30,
  );
  return out;
}

Float64List _synthVictory() {
  const notes = [587.33, 739.99, 880.0, 1046.5, 987.77, 1174.66, 1479.98];
  const noteDur = 0.10;
  final perNote = (sfxSampleRate * noteDur).round();
  final out = Float64List(perNote * notes.length);

  for (int n = 0; n < notes.length; n++) {
    double p = 0.0;
    final f = notes[n];
    final isLast = n == notes.length - 1;
    for (int i = 0; i < perNote; i++) {
      final tSec = i / sfxSampleRate;
      p += f / sfxSampleRate;
      final env = adsrEnvelope(
        timeSec: tSec,
        totalDurationSec: noteDur,
        attackSec: 0.005,
        decaySec: 0.028,
        sustainLevel: isLast ? 0.72 : 0.52,
        releaseSec: isLast ? 0.045 : 0.032,
      );
      final s = polyBlepSquare(p, f, sfxSampleRate.toDouble(), duty: 0.40) * 0.42 +
          polyBlepSaw(p * 2.0, f * 2.0, sfxSampleRate.toDouble()) * 0.28 +
          oscSine(p) * 0.30;
      out[n * perNote + i] = (s * env * 0.38).clamp(-0.95, 0.95);
    }
  }
  applyShortEcho(
    out,
    sampleRate: sfxSampleRate,
    delaySec: 0.08,
    feedback: 0.35,
    wetMix: 0.32,
  );
  return out;
}
