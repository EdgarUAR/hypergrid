import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Generador reproducible de SFX y música synthwave / danmaku local (P-05, MNT-02).
/// Produce archivos WAV PCM 16-bit mono 22050 Hz en `assets/audio/`.
/// Cada pista musical usa síntesis con precalentamiento + wrap-around crossfade y
/// cadencia armónica (turnaround V7 -> I) para repetir sin salto audible.
void main() {
  final outDir = Directory('assets/audio');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  // =========================================================================
  // 1) SFX cortos de combate (conservados)
  // =========================================================================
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

  // =========================================================================
  // 2) 13 Pistas musicales multi-sección con enlace continuo sin salto
  // =========================================================================
  _writeWav('assets/audio/bgm_menu.wav', _buildMenuTrack());
  _writeWav('assets/audio/bgm_stage_1.wav', _buildStage1Track());
  _writeWav('assets/audio/bgm_stage_2.wav', _buildStage2Track());
  _writeWav('assets/audio/bgm_stage_3.wav', _buildStage3Track());
  _writeWav('assets/audio/bgm_stage_4.wav', _buildStage4Track());
  _writeWav('assets/audio/bgm_stage_5.wav', _buildStage5Track());
  _writeWav('assets/audio/bgm_stage_6.wav', _buildStage6Track());
  _writeWav('assets/audio/bgm_boss_1.wav', _buildBoss1Track());
  _writeWav('assets/audio/bgm_boss_2.wav', _buildBoss2Track());
  _writeWav('assets/audio/bgm_boss_3.wav', _buildBoss3Track());
  _writeWav('assets/audio/bgm_boss_4.wav', _buildBoss4Track());
  _writeWav('assets/audio/bgm_boss_5.wav', _buildBoss5Track());
  _writeWav('assets/audio/bgm_boss_6.wav', _buildBoss6Track());

  stdout.writeln(
    'Audio sintetizado generado: 8 SFX + 13 pistas BGM (menu, stage 1..6, boss 1..6).',
  );
}

const int _sampleRate = 22050;

enum _Wave { sine, square, triangle, saw }

enum _LeadVoice {
  synthPad,
  chiptuneBright,
  crystalBell,
  zunBrass,
  voidSynth,
  hyperSaw,
  kotoPluck,
  mysticFlute,
}

class _Bar {
  const _Bar({
    required this.bass,
    required this.chord,
    required this.lead,
    this.harmony,
    this.drive = 1,
    this.fillAtEnd = false,
  });

  final int bass;
  final List<int> chord;
  final List<int> lead;
  final List<int>? harmony;
  final int drive;
  final bool fillAtEnd;
}

// ===========================================================================
// BGM MENU — 116 BPM, 16 compases (~33.1 s), La menor synthwave
// Turnaround final E7 (G# -> B -> E) resuelve continuo en Am del compás 1
// ===========================================================================
Float64List _buildMenuTrack() {
  const am = [57, 60, 64, 69];
  const fM = [53, 57, 60, 65];
  const cM = [60, 64, 67, 72];
  const gM = [55, 59, 62, 67];
  const dm = [50, 53, 57, 62];
  const e7 = [52, 56, 59, 64];

  const bars = <_Bar>[
    _Bar(bass: 45, chord: am, lead: [69, -1, 72, 76, -1, 74, 72, 71], drive: 0),
    _Bar(bass: 41, chord: fM, lead: [69, -1, 72, 74, -1, 72, 69, 67], drive: 0),
    _Bar(bass: 48, chord: cM, lead: [72, -1, 76, 79, -1, 76, 74, 72], drive: 0),
    _Bar(bass: 43, chord: gM, lead: [71, -1, 74, 72, 71, -1, 67, 68], drive: 0, fillAtEnd: true),

    _Bar(
      bass: 45,
      chord: am,
      lead: [76, -1, 74, 72, 74, 76, 81, -1],
      harmony: [69, -1, 69, 69, 69, 72, 76, -1],
      drive: 1,
    ),
    _Bar(
      bass: 41,
      chord: fM,
      lead: [79, 77, 76, 72, 74, -1, 72, 69],
      harmony: [72, -1, 72, 69, 69, -1, 69, 65],
      drive: 1,
    ),
    _Bar(
      bass: 48,
      chord: cM,
      lead: [76, -1, 79, 81, 79, 76, 74, 72],
      harmony: [72, -1, 76, 76, 76, 72, 71, 67],
      drive: 1,
    ),
    _Bar(
      bass: 43,
      chord: gM,
      lead: [74, -1, 76, 74, 71, -1, 72, 69],
      harmony: [71, -1, 71, 71, 67, -1, 67, 64],
      drive: 1,
      fillAtEnd: true,
    ),

    _Bar(bass: 38, chord: dm, lead: [74, -1, 77, 76, 74, 72, 74, -1], drive: 1),
    _Bar(bass: 45, chord: am, lead: [72, -1, 76, 79, 76, 74, 72, 71], drive: 1),
    _Bar(bass: 41, chord: fM, lead: [77, -1, 76, 74, 72, 74, 76, -1], drive: 1),
    _Bar(bass: 40, chord: e7, lead: [76, -1, 74, 72, 71, -1, 76, 79], drive: 2, fillAtEnd: true),

    _Bar(
      bass: 45,
      chord: am,
      lead: [81, -1, 79, 76, 79, 81, 84, -1],
      harmony: [76, -1, 76, 72, 76, 76, 81, -1],
      drive: 2,
    ),
    _Bar(
      bass: 41,
      chord: fM,
      lead: [81, -1, 79, 77, 76, 74, 72, 69],
      harmony: [77, -1, 76, 74, 72, 69, 69, 65],
      drive: 2,
    ),
    _Bar(
      bass: 43,
      chord: gM,
      lead: [79, -1, 76, 74, 72, 74, 76, 79],
      harmony: [74, -1, 71, 71, 67, 71, 74, 74],
      drive: 2,
    ),
    // Cierre en tono de enlace dominante E7 -> Am (69)
    _Bar(
      bass: 40,
      chord: e7,
      lead: [76, -1, 74, 71, 68, 71, 74, 71],
      harmony: [71, -1, 68, 64, 64, 68, 71, 68],
      drive: 1,
      fillAtEnd: true,
    ),
  ];

  return _synthTrack(
    bpm: 116,
    bars: bars,
    voice: _LeadVoice.synthPad,
    masterGain: 0.25,
    seed: 11,
  );
}

// ===========================================================================
// ESCENARIO 1 (Acto I · Torii — Santuario del Umbral)
// 132 BPM, 20 compases (~36.4 s), Mi menor + pentatónica japonesa
// Voz: kotoPluck | Turnaround B7 -> Em (76)
// ===========================================================================
Float64List _buildStage1Track() {
  const em = [52, 55, 59, 64];
  const cM = [48, 52, 55, 60];
  const dM = [50, 54, 57, 62];
  const gM = [55, 59, 62, 67];
  const am = [57, 60, 64, 69];
  const bm = [59, 62, 66, 71];
  const b7 = [47, 51, 54, 59];

  const bars = <_Bar>[
    // A: entrada nocturna al umbral del torii
    _Bar(bass: 40, chord: em, lead: [76, 79, 83, 81, 79, 76, 74, 76], drive: 0),
    _Bar(bass: 36, chord: cM, lead: [79, 81, 83, 79, 76, 74, 72, 74], drive: 0),
    _Bar(bass: 38, chord: dM, lead: [78, 81, 86, 83, 81, 79, 78, 74], drive: 1),
    _Bar(bass: 35, chord: b7, lead: [75, 78, 83, 81, 79, 78, 75, 71], drive: 1, fillAtEnd: true),

    // A': respuesta aguda con armonía en koto
    _Bar(
      bass: 40,
      chord: em,
      lead: [83, 86, 88, 86, 83, 79, 76, 79],
      harmony: [76, 79, 83, 79, 76, 74, 71, 74],
      drive: 1,
    ),
    _Bar(
      bass: 36,
      chord: cM,
      lead: [84, 83, 79, 76, 79, 83, 84, 81],
      harmony: [79, 76, 72, 72, 76, 79, 79, 76],
      drive: 1,
    ),
    _Bar(
      bass: 38,
      chord: dM,
      lead: [86, 83, 81, 78, 81, 83, 86, 88],
      harmony: [81, 78, 74, 74, 78, 78, 81, 83],
      drive: 1,
    ),
    _Bar(
      bass: 47,
      chord: bm,
      lead: [83, 81, 79, 78, 76, 74, 76, 79],
      harmony: [78, 76, 74, 71, 71, 71, 71, 74],
      drive: 1,
      fillAtEnd: true,
    ),

    // B: puente místico hacia el patio del santuario
    _Bar(bass: 45, chord: am, lead: [76, 79, 81, 83, 81, 79, 76, 74], drive: 1),
    _Bar(bass: 38, chord: dM, lead: [74, 78, 81, 86, 83, 81, 78, 74], drive: 1),
    _Bar(bass: 43, chord: gM, lead: [79, 83, 86, 88, 86, 83, 81, 79], drive: 1),
    _Bar(bass: 40, chord: em, lead: [83, 81, 79, 76, 79, 83, 81, 79], drive: 1, fillAtEnd: true),

    // C: avance decidido por las escalinatas
    _Bar(
      bass: 36,
      chord: cM,
      lead: [84, 86, 88, 86, 84, 83, 79, 83],
      harmony: [79, 81, 83, 81, 79, 76, 72, 76],
      drive: 2,
    ),
    _Bar(
      bass: 38,
      chord: dM,
      lead: [86, 88, 90, 88, 86, 83, 81, 83],
      harmony: [81, 83, 86, 83, 81, 78, 78, 78],
      drive: 2,
    ),
    _Bar(
      bass: 40,
      chord: em,
      lead: [88, 86, 83, 81, 79, 83, 86, 88],
      harmony: [83, 79, 76, 76, 76, 79, 83, 83],
      drive: 2,
    ),
    _Bar(
      bass: 35,
      chord: b7,
      lead: [87, 83, 81, 78, 79, 81, 83, 81],
      harmony: [83, 78, 75, 75, 75, 78, 79, 75],
      drive: 2,
      fillAtEnd: true,
    ),

    // C': cierre y enlace dominante B7 -> Em
    _Bar(
      bass: 45,
      chord: am,
      lead: [88, 86, 84, 81, 84, 86, 88, 84],
      harmony: [84, 81, 79, 76, 79, 81, 84, 79],
      drive: 2,
    ),
    _Bar(
      bass: 36,
      chord: cM,
      lead: [83, 84, 86, 84, 83, 79, 81, 83],
      harmony: [79, 79, 81, 79, 76, 72, 76, 79],
      drive: 2,
    ),
    _Bar(
      bass: 38,
      chord: dM,
      lead: [86, 84, 83, 81, 79, 78, 79, 81],
      harmony: [81, 79, 78, 74, 74, 74, 74, 78],
      drive: 2,
    ),
    _Bar(
      bass: 35,
      chord: b7,
      lead: [79, 78, 75, 78, 81, 79, 78, 75],
      harmony: [75, 71, 71, 75, 78, 75, 74, 71],
      drive: 1,
      fillAtEnd: true,
    ),
  ];

  return _synthTrack(
    bpm: 132,
    bars: bars,
    voice: _LeadVoice.kotoPluck,
    masterGain: 0.26,
    seed: 1011,
  );
}

// ===========================================================================
// ESCENARIO 2 (Acto II · Linterna — Sendero de Linternas)
// 136 BPM, 20 compases (~35.3 s), Re menor / escala Yo festiva sincopada
// Voz: kotoPluck | Turnaround A7 -> Dm (74)
// ===========================================================================
Float64List _buildStage2Track() {
  const dm = [50, 53, 57, 62];
  const fM = [53, 57, 60, 65];
  const gM = [55, 58, 62, 67]; // Gm7/Bb color procesión
  const cM = [48, 52, 55, 60];
  const bb = [58, 62, 65, 70];
  const a7 = [45, 49, 52, 57];

  const bars = <_Bar>[
    // A: faroles cálidos flotando en el sendero
    _Bar(bass: 38, chord: dm, lead: [74, -1, 77, 79, 81, -1, 79, 77], drive: 0),
    _Bar(bass: 41, chord: fM, lead: [77, -1, 81, 84, 86, -1, 84, 81], drive: 0),
    _Bar(bass: 43, chord: gM, lead: [79, 81, 82, 81, 79, 77, 79, -1], drive: 1),
    _Bar(bass: 45, chord: a7, lead: [81, -1, 79, 76, 73, 76, 79, 76], drive: 1, fillAtEnd: true),

    // A': síncopa alegre con respuesta de koto agudo
    _Bar(
      bass: 38,
      chord: dm,
      lead: [81, 84, 86, -1, 84, 81, 79, 77],
      harmony: [74, 77, 81, -1, 79, 77, 74, 74],
      drive: 1,
    ),
    _Bar(
      bass: 46,
      chord: bb,
      lead: [82, 84, 86, 84, 82, 79, 81, -1],
      harmony: [77, 79, 82, 79, 77, 74, 77, -1],
      drive: 1,
    ),
    _Bar(
      bass: 48,
      chord: cM,
      lead: [84, 86, 88, 86, 84, 81, 79, 76],
      harmony: [79, 81, 84, 81, 79, 76, 74, 72],
      drive: 1,
    ),
    _Bar(
      bass: 45,
      chord: a7,
      lead: [81, -1, 79, 77, 76, -1, 73, 76],
      harmony: [76, -1, 73, 73, 69, -1, 69, 73],
      drive: 1,
      fillAtEnd: true,
    ),

    // B: baile de luciérnagas en el puente de madera
    _Bar(bass: 46, chord: bb, lead: [77, 82, 86, 82, 84, 82, 79, 77], drive: 1),
    _Bar(bass: 48, chord: cM, lead: [79, 84, 88, 84, 86, 84, 81, 79], drive: 1),
    _Bar(bass: 38, chord: dm, lead: [81, 86, 89, 86, 84, 81, 79, 77], drive: 2),
    _Bar(bass: 41, chord: fM, lead: [84, 81, 79, 77, 81, 84, 81, 77], drive: 2, fillAtEnd: true),

    // C: procesión iluminada en crescendo
    _Bar(
      bass: 43,
      chord: gM,
      lead: [86, 84, 82, 81, 79, 82, 86, -1],
      harmony: [82, 79, 77, 77, 74, 79, 82, -1],
      drive: 2,
    ),
    _Bar(
      bass: 48,
      chord: cM,
      lead: [88, 86, 84, 81, 79, 84, 88, 86],
      harmony: [84, 81, 79, 76, 76, 79, 84, 81],
      drive: 2,
    ),
    _Bar(
      bass: 38,
      chord: dm,
      lead: [89, 86, 84, 81, 84, 86, 89, 86],
      harmony: [86, 81, 79, 77, 79, 81, 86, 81],
      drive: 2,
    ),
    _Bar(
      bass: 45,
      chord: a7,
      lead: [85, -1, 84, 81, 79, 76, 79, 81],
      harmony: [81, -1, 79, 76, 73, 73, 76, 76],
      drive: 2,
      fillAtEnd: true,
    ),

    // C': cierre dorado hacia A7 -> Dm
    _Bar(
      bass: 46,
      chord: bb,
      lead: [86, 84, 82, 79, 82, 84, 86, 82],
      harmony: [82, 79, 77, 74, 77, 79, 82, 77],
      drive: 2,
    ),
    _Bar(
      bass: 48,
      chord: cM,
      lead: [84, 86, 88, 84, 81, 79, 81, 84],
      harmony: [79, 81, 84, 79, 76, 74, 76, 79],
      drive: 2,
    ),
    _Bar(
      bass: 38,
      chord: dm,
      lead: [86, 84, 81, 79, 77, 79, 81, 77],
      harmony: [81, 79, 77, 74, 74, 74, 77, 74],
      drive: 2,
    ),
    _Bar(
      bass: 45,
      chord: a7,
      lead: [79, 76, 73, 76, 79, 77, 76, 73],
      harmony: [76, 73, 69, 73, 76, 73, 73, 69],
      drive: 1,
      fillAtEnd: true,
    ),
  ];

  return _synthTrack(
    bpm: 136,
    bars: bars,
    voice: _LeadVoice.kotoPluck,
    masterGain: 0.26,
    seed: 1022,
  );
}

// ===========================================================================
// ESCENARIO 3 (Acto III · Bambú — Bosque de Bambú Espectral)
// 120 BPM, 16 compases (32.0 s), Fa# menor dórico neblinoso
// Voz: mysticFlute | Turnaround C#7 -> F#m (78)
// ===========================================================================
Float64List _buildStage3Track() {
  const fsm = [54, 57, 61, 66];
  const dM = [50, 54, 57, 62];
  const eM = [52, 56, 59, 64];
  const bm = [59, 62, 66, 71];
  const aM = [57, 61, 64, 69];
  const cs7 = [49, 53, 56, 61];

  const bars = <_Bar>[
    // A: brisa espectral entre cañas de bambú
    _Bar(bass: 42, chord: fsm, lead: [78, -1, 81, -1, 85, -1, 83, 81], drive: 0),
    _Bar(bass: 38, chord: dM, lead: [78, -1, 81, 83, 86, -1, 83, 81], drive: 0),
    _Bar(bass: 40, chord: eM, lead: [80, -1, 83, 85, 88, -1, 85, 83], drive: 1),
    _Bar(bass: 37, chord: cs7, lead: [80, -1, 77, 80, 83, -1, 80, 77], drive: 1, fillAtEnd: true),

    // A': flauta etérea duplicada con eco suave
    _Bar(
      bass: 42,
      chord: fsm,
      lead: [85, -1, 88, 90, 88, 85, 83, 81],
      harmony: [78, -1, 81, 85, 81, 78, 78, 76],
      drive: 1,
    ),
    _Bar(
      bass: 47,
      chord: bm,
      lead: [83, -1, 86, 85, 83, 81, 78, 81],
      harmony: [78, -1, 81, 81, 78, 76, 74, 76],
      drive: 1,
    ),
    _Bar(
      bass: 40,
      chord: eM,
      lead: [83, 85, 88, 85, 83, 80, 76, 80],
      harmony: [76, 80, 83, 80, 76, 76, 71, 76],
      drive: 1,
    ),
    _Bar(
      bass: 37,
      chord: cs7,
      lead: [85, -1, 83, 80, 77, -1, 73, 77],
      harmony: [80, -1, 77, 73, 73, -1, 68, 73],
      drive: 1,
      fillAtEnd: true,
    ),

    // B: claros de luna que atraviesan la niebla
    _Bar(
      bass: 38,
      chord: dM,
      lead: [81, -1, 86, 90, 88, 86, 83, 81],
      harmony: [74, -1, 81, 86, 83, 81, 78, 76],
      drive: 2,
    ),
    _Bar(
      bass: 45,
      chord: aM,
      lead: [85, -1, 88, 93, 90, 88, 85, 81],
      harmony: [81, -1, 85, 88, 85, 85, 81, 76],
      drive: 2,
    ),
    _Bar(
      bass: 47,
      chord: bm,
      lead: [86, 85, 83, 81, 78, 81, 83, 86],
      harmony: [83, 81, 78, 78, 74, 78, 78, 83],
      drive: 2,
    ),
    _Bar(
      bass: 40,
      chord: eM,
      lead: [88, -1, 85, 83, 80, 76, 80, 83],
      harmony: [83, -1, 80, 80, 76, 71, 76, 80],
      drive: 2,
      fillAtEnd: true,
    ),

    // C: desenlace brumoso hacia C#7 -> F#m
    _Bar(
      bass: 42,
      chord: fsm,
      lead: [90, -1, 88, 85, 83, 81, 85, -1],
      harmony: [85, -1, 83, 81, 78, 78, 81, -1],
      drive: 2,
    ),
    _Bar(
      bass: 38,
      chord: dM,
      lead: [86, 85, 83, 81, 78, 81, 83, 86],
      harmony: [81, 81, 78, 78, 74, 78, 78, 81],
      drive: 2,
    ),
    _Bar(
      bass: 47,
      chord: bm,
      lead: [83, 81, 78, 76, 78, 81, 83, 81],
      harmony: [78, 76, 74, 74, 74, 78, 78, 76],
      drive: 1,
    ),
    _Bar(
      bass: 37,
      chord: cs7,
      lead: [80, -1, 77, 80, 83, 80, 77, 73],
      harmony: [77, -1, 73, 77, 80, 77, 73, 71],
      drive: 1,
      fillAtEnd: true,
    ),
  ];

  return _synthTrack(
    bpm: 120,
    bars: bars,
    voice: _LeadVoice.mysticFlute,
    masterGain: 0.26,
    seed: 1033,
  );
}

// ===========================================================================
// ESCENARIO 4 (Acto IV · Espejo — Pabellón del Espejo)
// 138 BPM, 20 compases (~34.8 s), Do menor melancólico con eco espejo
// Voz: crystalBell | Turnaround G7 -> Cm (72)
// ===========================================================================
Float64List _buildStage4Track() {
  const cm = [48, 51, 55, 60];
  const ab = [56, 60, 63, 68];
  const fm = [53, 56, 60, 65];
  const eb = [51, 55, 58, 63];
  const bb = [58, 62, 65, 70];
  const g7 = [55, 59, 62, 67];

  const bars = <_Bar>[
    // A: reflejos cristalinos y pétalos suspendidos
    _Bar(bass: 36, chord: cm, lead: [72, -1, 79, 75, 74, 75, 79, 84], drive: 0),
    _Bar(bass: 44, chord: ab, lead: [80, -1, 84, 87, 86, 84, 80, 79], drive: 0),
    _Bar(bass: 41, chord: fm, lead: [77, -1, 80, 84, 87, 84, 80, 77], drive: 1),
    _Bar(bass: 43, chord: g7, lead: [79, 83, 86, 83, 79, 77, 74, 79], drive: 1, fillAtEnd: true),

    // A': diálogo en espejo (armonía responde en contrapunto)
    _Bar(
      bass: 36,
      chord: cm,
      lead: [84, 83, 84, 87, 86, 84, 79, -1],
      harmony: [79, 77, 79, 84, 83, 79, 75, -1],
      drive: 1,
    ),
    _Bar(
      bass: 39,
      chord: eb,
      lead: [87, 86, 82, 79, 82, 86, 87, 84],
      harmony: [82, 79, 79, 75, 79, 82, 82, 79],
      drive: 1,
    ),
    _Bar(
      bass: 41,
      chord: fm,
      lead: [84, 80, 77, 80, 84, 87, 89, 84],
      harmony: [80, 77, 72, 77, 80, 84, 84, 80],
      drive: 1,
    ),
    _Bar(
      bass: 43,
      chord: g7,
      lead: [86, -1, 83, 79, 77, -1, 74, 79],
      harmony: [79, -1, 77, 74, 71, -1, 71, 74],
      drive: 1,
      fillAtEnd: true,
    ),

    // B: vals de sombras simétricas en el salón
    _Bar(bass: 44, chord: ab, lead: [80, 84, 87, 84, 80, 84, 87, 91], drive: 1),
    _Bar(bass: 46, chord: bb, lead: [82, 86, 89, 86, 82, 86, 89, 92], drive: 1),
    _Bar(bass: 36, chord: cm, lead: [91, 87, 84, 87, 91, 89, 87, 84], drive: 2),
    _Bar(bass: 43, chord: g7, lead: [89, 86, 83, 79, 83, 86, 89, 86], drive: 2, fillAtEnd: true),

    // C: clímax especular con doblado octavado
    _Bar(
      bass: 36,
      chord: cm,
      lead: [91, -1, 87, 84, 86, 87, 91, -1],
      harmony: [84, -1, 84, 79, 83, 84, 87, -1],
      drive: 2,
    ),
    _Bar(
      bass: 44,
      chord: ab,
      lead: [92, -1, 91, 87, 84, 87, 91, 87],
      harmony: [87, -1, 84, 80, 80, 84, 87, 84],
      drive: 2,
    ),
    _Bar(
      bass: 41,
      chord: fm,
      lead: [89, 87, 84, 80, 84, 89, 92, 89],
      harmony: [84, 80, 77, 77, 80, 84, 87, 84],
      drive: 2,
    ),
    _Bar(
      bass: 39,
      chord: eb,
      lead: [87, -1, 86, 82, 79, 82, 86, 82],
      harmony: [82, -1, 82, 79, 75, 79, 82, 79],
      drive: 2,
      fillAtEnd: true,
    ),

    // C': retorno cristalino hacia G7 -> Cm
    _Bar(
      bass: 41,
      chord: fm,
      lead: [84, 87, 89, 87, 84, 80, 77, 80],
      harmony: [80, 84, 84, 80, 77, 77, 72, 77],
      drive: 2,
    ),
    _Bar(
      bass: 44,
      chord: ab,
      lead: [87, 84, 80, 79, 80, 84, 87, 84],
      harmony: [80, 80, 75, 75, 75, 80, 84, 80],
      drive: 2,
    ),
    _Bar(
      bass: 36,
      chord: cm,
      lead: [84, 83, 79, 75, 79, 83, 84, 79],
      harmony: [79, 75, 75, 72, 75, 79, 79, 75],
      drive: 1,
    ),
    _Bar(
      bass: 43,
      chord: g7,
      lead: [83, 79, 77, 74, 77, 79, 83, 79],
      harmony: [79, 74, 74, 71, 74, 74, 77, 74],
      drive: 1,
      fillAtEnd: true,
    ),
  ];

  return _synthTrack(
    bpm: 138,
    bars: bars,
    voice: _LeadVoice.crystalBell,
    masterGain: 0.26,
    seed: 1044,
  );
}

// ===========================================================================
// ESCENARIO 5 (Acto V · Eclipse — Escalera del Eclipse)
// 146 BPM, 20 compases (~32.9 s), Sol# menor cósmico tenso e hipnótico
// Voz: mysticFlute | Turnaround D#7 -> G#m (80)
// ===========================================================================
Float64List _buildStage5Track() {
  const gsm = [56, 59, 63, 68];
  const eM = [52, 56, 59, 64];
  const fs = [54, 58, 61, 66];
  const csm = [49, 52, 56, 61];
  const bM = [59, 63, 66, 71];
  const ds7 = [51, 55, 58, 63];

  const bars = <_Bar>[
    // A: ascenso orbital bajo el cielo oscurecido
    _Bar(bass: 44, chord: gsm, lead: [80, -1, 83, 87, 85, 83, 82, 80], drive: 1),
    _Bar(bass: 40, chord: eM, lead: [83, -1, 85, 88, 87, 83, 80, 78], drive: 1),
    _Bar(bass: 42, chord: fs, lead: [82, -1, 85, 90, 88, 85, 83, 82], drive: 1),
    _Bar(bass: 39, chord: ds7, lead: [79, -1, 82, 87, 85, 83, 82, 79], drive: 1, fillAtEnd: true),

    // A': pulso estelar con armonía suspensiva
    _Bar(
      bass: 44,
      chord: gsm,
      lead: [87, 88, 87, 83, 80, 83, 87, -1],
      harmony: [80, -1, 83, 80, 75, 80, 83, -1],
      drive: 1,
    ),
    _Bar(
      bass: 40,
      chord: eM,
      lead: [88, 87, 83, 80, 83, 87, 88, 85],
      harmony: [83, 80, 76, 76, 80, 83, 83, 80],
      drive: 1,
    ),
    _Bar(
      bass: 42,
      chord: fs,
      lead: [90, 88, 85, 82, 85, 88, 90, 87],
      harmony: [85, 82, 78, 78, 82, 85, 85, 82],
      drive: 2,
    ),
    _Bar(
      bass: 39,
      chord: ds7,
      lead: [87, -1, 85, 83, 82, -1, 79, 82],
      harmony: [82, -1, 79, 78, 75, -1, 75, 79],
      drive: 2,
      fillAtEnd: true,
    ),

    // B: umbral lunar en el cielo alto
    _Bar(bass: 37, chord: csm, lead: [80, -1, 83, 85, -1, 83, 80, 78], drive: 1),
    _Bar(bass: 42, chord: fs, lead: [78, -1, 82, 85, -1, 87, 85, 82], drive: 1),
    _Bar(bass: 47, chord: bM, lead: [83, -1, 87, 90, -1, 87, 85, 83], drive: 2),
    _Bar(bass: 44, chord: gsm, lead: [87, -1, 85, 83, 80, 83, 87, 83], drive: 2, fillAtEnd: true),

    // C: vórtice gravitacional antes de Tsukuyomi
    _Bar(
      bass: 40,
      chord: eM,
      lead: [88, 87, 85, 83, 80, 83, 88, -1],
      harmony: [83, 80, 80, 76, 76, 80, 83, -1],
      drive: 2,
    ),
    _Bar(
      bass: 42,
      chord: fs,
      lead: [90, 88, 87, 85, 82, 85, 90, 88],
      harmony: [85, 85, 82, 82, 78, 82, 85, 85],
      drive: 2,
    ),
    _Bar(
      bass: 44,
      chord: gsm,
      lead: [92, -1, 90, 87, 83, 87, 92, -1],
      harmony: [87, -1, 87, 83, 80, 83, 87, -1],
      drive: 2,
    ),
    _Bar(
      bass: 39,
      chord: ds7,
      lead: [91, -1, 87, 85, 82, 79, 82, 87],
      harmony: [87, -1, 82, 79, 79, 75, 79, 82],
      drive: 2,
      fillAtEnd: true,
    ),

    // C': cierre hipnótico D#7 -> G#m
    _Bar(
      bass: 37,
      chord: csm,
      lead: [88, 87, 85, 83, 80, 83, 85, 88],
      harmony: [85, 83, 80, 80, 76, 80, 83, 85],
      drive: 2,
    ),
    _Bar(
      bass: 40,
      chord: eM,
      lead: [87, 85, 83, 80, 83, 85, 87, 83],
      harmony: [83, 80, 80, 76, 80, 80, 83, 80],
      drive: 2,
    ),
    _Bar(
      bass: 42,
      chord: fs,
      lead: [85, 83, 82, 80, 78, 80, 82, 85],
      harmony: [82, 78, 78, 78, 75, 78, 78, 82],
      drive: 2,
    ),
    _Bar(
      bass: 39,
      chord: ds7,
      lead: [82, -1, 79, 82, 85, 83, 82, 79],
      harmony: [79, -1, 75, 79, 82, 79, 78, 75],
      drive: 1,
      fillAtEnd: true,
    ),
  ];

  return _synthTrack(
    bpm: 146,
    bars: bars,
    voice: _LeadVoice.mysticFlute,
    masterGain: 0.27,
    seed: 1055,
  );
}

// ===========================================================================
// ESCENARIO 6 (Acto VI · Luna Roja — Altar de la Luna Carmesí)
// 152 BPM, 20 compases (~31.6 s), La menor frigio urgente y majestuoso
// Voz: zunBrass | Turnaround E7 -> Am (81)
// ===========================================================================
Float64List _buildStage6Track() {
  const am = [57, 60, 64, 69];
  const bb = [58, 62, 65, 70]; // IIb napolitano / frigio carmesí
  const gM = [55, 59, 62, 67];
  const fM = [53, 57, 60, 65];
  const dm = [50, 53, 57, 62];
  const e7 = [52, 56, 59, 64];

  const bars = <_Bar>[
    // A: marcha carmesí hacia el altar final
    _Bar(bass: 45, chord: am, lead: [81, 82, 84, 86, 88, 86, 84, 81], drive: 1),
    _Bar(bass: 46, chord: bb, lead: [82, 86, 89, 88, 86, 82, 81, 82], drive: 1),
    _Bar(bass: 43, chord: gM, lead: [83, 86, 91, 88, 86, 83, 81, 79], drive: 1),
    _Bar(bass: 40, chord: e7, lead: [80, 83, 88, 86, 83, 80, 76, 80], drive: 2, fillAtEnd: true),

    // A': respuesta solemne con metales
    _Bar(
      bass: 45,
      chord: am,
      lead: [88, 89, 88, 84, 81, 84, 88, -1],
      harmony: [81, 84, 84, 81, 76, 81, 84, -1],
      drive: 2,
    ),
    _Bar(
      bass: 46,
      chord: bb,
      lead: [89, 88, 86, 82, 86, 89, 93, 89],
      harmony: [84, 82, 82, 77, 82, 84, 89, 84],
      drive: 2,
    ),
    _Bar(
      bass: 41,
      chord: fM,
      lead: [93, 91, 89, 88, 86, 84, 81, 84],
      harmony: [89, 88, 84, 84, 81, 81, 77, 81],
      drive: 2,
    ),
    _Bar(
      bass: 40,
      chord: e7,
      lead: [92, -1, 88, 86, 83, 80, 83, 88],
      harmony: [88, -1, 83, 83, 80, 76, 80, 83],
      drive: 2,
      fillAtEnd: true,
    ),

    // B: fanfarria previa al sello HYPERGRID-Ω
    _Bar(bass: 38, chord: dm, lead: [86, 89, 93, 89, 86, 84, 81, 86], drive: 2),
    _Bar(bass: 45, chord: am, lead: [88, 91, 93, 91, 88, 84, 81, 84], drive: 2),
    _Bar(bass: 46, chord: bb, lead: [89, 93, 94, 93, 89, 86, 82, 86], drive: 2),
    _Bar(bass: 40, chord: e7, lead: [92, 91, 88, 86, 83, 86, 88, 92], drive: 2, fillAtEnd: true),

    // C: tormenta de ofudas bajo la luna roja
    _Bar(
      bass: 41,
      chord: fM,
      lead: [93, -1, 91, 89, 88, 89, 93, -1],
      harmony: [89, -1, 88, 84, 84, 84, 89, -1],
      drive: 2,
    ),
    _Bar(
      bass: 43,
      chord: gM,
      lead: [91, -1, 89, 88, 86, 88, 91, 95],
      harmony: [86, -1, 86, 83, 83, 83, 86, 91],
      drive: 2,
    ),
    _Bar(
      bass: 45,
      chord: am,
      lead: [96, 95, 93, 91, 88, 91, 93, 96],
      harmony: [91, 91, 88, 88, 84, 88, 88, 93],
      drive: 2,
    ),
    _Bar(
      bass: 40,
      chord: e7,
      lead: [95, -1, 92, 88, 86, 83, 86, 88],
      harmony: [91, -1, 88, 83, 83, 80, 83, 83],
      drive: 2,
      fillAtEnd: true,
    ),

    // C': última escalada y cadencia E7 -> Am
    _Bar(
      bass: 46,
      chord: bb,
      lead: [94, 93, 89, 86, 89, 93, 94, 89],
      harmony: [89, 89, 86, 82, 86, 89, 89, 86],
      drive: 2,
    ),
    _Bar(
      bass: 41,
      chord: fM,
      lead: [93, 91, 89, 88, 84, 88, 89, 93],
      harmony: [89, 88, 84, 84, 81, 84, 84, 89],
      drive: 2,
    ),
    _Bar(
      bass: 38,
      chord: dm,
      lead: [89, 88, 86, 84, 81, 84, 86, 89],
      harmony: [86, 84, 81, 81, 77, 81, 81, 86],
      drive: 2,
    ),
    _Bar(
      bass: 40,
      chord: e7,
      lead: [88, 86, 83, 80, 83, 86, 83, 80],
      harmony: [83, 83, 80, 76, 80, 83, 80, 76],
      drive: 1,
      fillAtEnd: true,
    ),
  ];

  return _synthTrack(
    bpm: 152,
    bars: bars,
    voice: _LeadVoice.zunBrass,
    masterGain: 0.27,
    seed: 1066,
  );
}

// ===========================================================================
// JEFE 1 (AXIOM-01 · Sector Cian) — 146 BPM, 24 compases (~39.5 s), Mi menor
// Carácter: cibernético preciso, pulsos ortogonales, turnaround B7 -> Em
// ===========================================================================
Float64List _buildBoss1Track() {
  const em = [52, 55, 59, 64];
  const dM = [50, 54, 57, 62];
  const cM = [48, 52, 55, 60];
  const b7 = [47, 51, 54, 59];
  const am = [57, 60, 64, 69];
  const gM = [55, 59, 62, 67];

  const bars = <_Bar>[
    // A: motivo ortogonal staccato y limpio
    _Bar(bass: 40, chord: em, lead: [76, 79, 83, 79, 76, 79, 86, 83], drive: 1),
    _Bar(bass: 38, chord: dM, lead: [74, 78, 81, 78, 74, 78, 84, 81], drive: 1),
    _Bar(bass: 36, chord: cM, lead: [72, 76, 79, 84, 83, 79, 76, 72], drive: 1),
    _Bar(bass: 35, chord: b7, lead: [75, -1, 78, 81, 83, 81, 78, 75], drive: 1, fillAtEnd: true),

    // A': respuesta aguda con armonía
    _Bar(
      bass: 40,
      chord: em,
      lead: [83, 86, 88, 86, 83, 79, 83, -1],
      harmony: [76, 79, 83, 79, 76, 74, 76, -1],
      drive: 1,
    ),
    _Bar(
      bass: 38,
      chord: dM,
      lead: [81, 84, 86, 84, 81, 78, 81, 78],
      harmony: [78, 81, 81, 78, 74, 74, 78, 74],
      drive: 1,
    ),
    _Bar(
      bass: 36,
      chord: cM,
      lead: [84, 83, 79, 83, 84, 88, 86, 84],
      harmony: [79, 76, 72, 76, 79, 84, 81, 79],
      drive: 1,
    ),
    _Bar(
      bass: 35,
      chord: b7,
      lead: [83, -1, 81, 79, 78, 75, 78, 81],
      harmony: [78, -1, 75, 74, 71, 71, 75, 78],
      drive: 1,
      fillAtEnd: true,
    ),

    // B: sección perimetral Am -> G -> C -> B7
    _Bar(bass: 45, chord: am, lead: [81, -1, 84, 83, 81, 79, 76, 79], drive: 0),
    _Bar(bass: 43, chord: gM, lead: [79, -1, 83, 86, -1, 83, 81, 79], drive: 0),
    _Bar(bass: 36, chord: cM, lead: [84, -1, 83, 79, 76, 79, 83, 84], drive: 1),
    _Bar(bass: 35, chord: b7, lead: [83, -1, 81, 78, 75, 78, 81, 83], drive: 2, fillAtEnd: true),

    // B': tensión creciente
    _Bar(bass: 40, chord: em, lead: [88, 86, 83, 79, 83, 86, 88, -1], drive: 1),
    _Bar(bass: 38, chord: dM, lead: [86, 84, 81, 78, 81, 84, 86, -1], drive: 1),
    _Bar(bass: 36, chord: cM, lead: [84, 86, 88, 84, 83, 84, 88, 91], drive: 2),
    _Bar(bass: 35, chord: b7, lead: [90, -1, 87, 83, 87, 90, 91, 87], drive: 2, fillAtEnd: true),

    // C (1-4): clímax Malla Perimetral
    _Bar(
      bass: 40,
      chord: em,
      lead: [88, -1, 86, 83, 86, 88, 91, -1],
      harmony: [83, -1, 79, 76, 79, 83, 88, -1],
      drive: 2,
    ),
    _Bar(
      bass: 36,
      chord: cM,
      lead: [88, 86, 84, 83, 84, 86, 88, 84],
      harmony: [84, 81, 79, 76, 79, 81, 84, 79],
      drive: 2,
    ),
    _Bar(
      bass: 38,
      chord: dM,
      lead: [86, -1, 84, 81, 83, 84, 86, 83],
      harmony: [81, -1, 78, 74, 78, 81, 81, 78],
      drive: 2,
    ),
    _Bar(
      bass: 43,
      chord: gM,
      lead: [83, -1, 86, 88, 91, 88, 86, 83],
      harmony: [79, -1, 83, 83, 86, 83, 79, 79],
      drive: 2,
      fillAtEnd: true,
    ),

    // C (5-8): cierre y enlace continuo al compás 1
    _Bar(
      bass: 45,
      chord: am,
      lead: [84, 83, 81, 79, 81, 83, 84, 81],
      harmony: [81, 79, 76, 74, 76, 79, 81, 76],
      drive: 2,
    ),
    _Bar(
      bass: 36,
      chord: cM,
      lead: [83, -1, 84, 83, 79, 76, 79, 83],
      harmony: [79, -1, 79, 76, 72, 72, 76, 79],
      drive: 2,
    ),
    _Bar(
      bass: 38,
      chord: dM,
      lead: [81, -1, 84, 86, 84, 81, 78, 74],
      harmony: [78, -1, 81, 81, 78, 74, 74, 70],
      drive: 2,
    ),
    _Bar(
      bass: 35,
      chord: b7,
      lead: [75, -1, 78, 81, 83, 81, 78, 75],
      harmony: [71, -1, 75, 78, 79, 78, 75, 71],
      drive: 1,
      fillAtEnd: true,
    ),
  ];

  return _synthTrack(
    bpm: 146,
    bars: bars,
    voice: _LeadVoice.chiptuneBright,
    masterGain: 0.27,
    seed: 101,
  );
}

// ===========================================================================
// JEFE 2 (VECTOR-IX · Sector Ámbar) — 152 BPM, 24 compases (~37.9 s), Fa# menor
// Carácter: cinético, saltos de octava y síncopa rápida, turnaround C#7 -> F#m
// ===========================================================================
Float64List _buildBoss2Track() {
  const fsm = [54, 57, 61, 66];
  const dM = [50, 54, 57, 62];
  const eM = [52, 56, 59, 64];
  const cs7 = [49, 53, 56, 61];
  const bm = [59, 62, 66, 71];
  const aM = [57, 61, 64, 69];

  const bars = <_Bar>[
    // A: pulso cinético en F#m -> D -> E -> C#7
    _Bar(bass: 42, chord: fsm, lead: [78, 81, 85, 84, 85, 90, 88, 85], drive: 1),
    _Bar(bass: 38, chord: dM, lead: [86, -1, 85, 81, 78, 81, 86, 85], drive: 1),
    _Bar(bass: 40, chord: eM, lead: [83, -1, 85, 88, 86, 85, 83, 80], drive: 1),
    _Bar(bass: 37, chord: cs7, lead: [81, 80, 77, 80, 83, 85, 83, 80], drive: 1, fillAtEnd: true),

    // A': respuesta armonizada
    _Bar(
      bass: 42,
      chord: fsm,
      lead: [90, 88, 85, 81, 85, 88, 90, -1],
      harmony: [85, 81, 78, 78, 81, 85, 85, -1],
      drive: 1,
    ),
    _Bar(
      bass: 38,
      chord: dM,
      lead: [88, 86, 85, 81, 86, 88, 90, 86],
      harmony: [81, 81, 78, 74, 81, 81, 86, 81],
      drive: 1,
    ),
    _Bar(
      bass: 40,
      chord: eM,
      lead: [88, -1, 86, 83, 85, 86, 88, 85],
      harmony: [83, -1, 80, 76, 80, 83, 83, 80],
      drive: 1,
    ),
    _Bar(
      bass: 37,
      chord: cs7,
      lead: [85, -1, 83, 80, 77, 80, 83, 85],
      harmony: [80, -1, 77, 73, 73, 77, 80, 80],
      drive: 1,
      fillAtEnd: true,
    ),

    // B: órbita de resonancia Bm -> A -> D -> C#7
    _Bar(bass: 47, chord: bm, lead: [83, -1, 86, 90, -1, 88, 86, 83], drive: 0),
    _Bar(bass: 45, chord: aM, lead: [81, -1, 85, 88, -1, 86, 85, 81], drive: 0),
    _Bar(bass: 38, chord: dM, lead: [86, -1, 85, 81, 78, 81, 85, 86], drive: 1),
    _Bar(bass: 37, chord: cs7, lead: [85, -1, 83, 80, 77, 80, 85, 89], drive: 2, fillAtEnd: true),

    // B': escalada rápida
    _Bar(bass: 42, chord: fsm, lead: [90, 88, 85, 81, 85, 90, 93, -1], drive: 1),
    _Bar(bass: 40, chord: eM, lead: [92, 88, 86, 83, 86, 88, 92, -1], drive: 1),
    _Bar(bass: 38, chord: dM, lead: [93, -1, 90, 86, 85, 86, 90, 93], drive: 2),
    _Bar(bass: 37, chord: cs7, lead: [92, -1, 89, 85, 83, 85, 89, 92], drive: 2, fillAtEnd: true),

    // C (1-4): clímax Sobrecarga Vectorial
    _Bar(
      bass: 42,
      chord: fsm,
      lead: [93, -1, 90, 88, 85, 88, 90, 93],
      harmony: [85, -1, 85, 81, 78, 81, 85, 88],
      drive: 2,
    ),
    _Bar(
      bass: 38,
      chord: dM,
      lead: [90, -1, 88, 86, 85, 86, 88, 90],
      harmony: [86, -1, 81, 81, 78, 81, 85, 86],
      drive: 2,
    ),
    _Bar(
      bass: 40,
      chord: eM,
      lead: [88, -1, 86, 83, 80, 83, 88, 92],
      harmony: [83, -1, 80, 76, 76, 80, 83, 88],
      drive: 2,
    ),
    _Bar(
      bass: 45,
      chord: aM,
      lead: [93, -1, 90, 88, 85, 81, 85, 88],
      harmony: [88, -1, 85, 81, 81, 76, 81, 85],
      drive: 2,
      fillAtEnd: true,
    ),

    // C (5-8): enlace armónico C#7 -> F#m (78)
    _Bar(
      bass: 47,
      chord: bm,
      lead: [90, 86, 83, 86, 90, 93, 90, 86],
      harmony: [86, 83, 78, 83, 86, 90, 86, 83],
      drive: 2,
    ),
    _Bar(
      bass: 38,
      chord: dM,
      lead: [88, -1, 86, 81, 78, 81, 86, 85],
      harmony: [81, -1, 81, 78, 74, 78, 81, 81],
      drive: 2,
    ),
    _Bar(
      bass: 40,
      chord: eM,
      lead: [83, 86, 88, 86, 83, 80, 76, 80],
      harmony: [79, 83, 83, 80, 76, 76, 71, 76],
      drive: 2,
    ),
    _Bar(
      bass: 37,
      chord: cs7,
      lead: [81, -1, 80, 77, 73, 77, 80, 77],
      harmony: [77, -1, 73, 73, 68, 73, 77, 73],
      drive: 1,
      fillAtEnd: true,
    ),
  ];

  return _synthTrack(
    bpm: 152,
    bars: bars,
    voice: _LeadVoice.chiptuneBright,
    masterGain: 0.27,
    seed: 202,
  );
}

// ===========================================================================
// JEFE 3 (KRYPTOS-3 · Sector Esmeralda) — 148 BPM, 24 compases (~38.9 s), Sol menor
// Carácter: cristalino / fractal con timbre crystalBell, turnaround D7 -> Gm
// ===========================================================================
Float64List _buildBoss3Track() {
  const gm = [55, 58, 62, 67];
  const eb = [51, 55, 58, 63];
  const fM = [53, 57, 60, 65];
  const d7 = [50, 54, 57, 62];
  const cm = [48, 51, 55, 60];
  const bb = [46, 50, 53, 58];

  const bars = <_Bar>[
    // A: cascadas fractales en Gm -> Eb -> F -> D7
    _Bar(bass: 43, chord: gm, lead: [79, 82, 86, 82, 79, 86, 91, 86], drive: 1),
    _Bar(bass: 39, chord: eb, lead: [79, 82, 87, 82, 79, 87, 89, 86], drive: 1),
    _Bar(bass: 41, chord: fM, lead: [81, 84, 89, 84, 81, 86, 84, 81], drive: 1),
    _Bar(bass: 38, chord: d7, lead: [82, -1, 81, 78, 74, 78, 81, 78], drive: 1, fillAtEnd: true),

    // A': dúo cristalino
    _Bar(
      bass: 43,
      chord: gm,
      lead: [86, 91, 89, 86, 82, 86, 91, -1],
      harmony: [79, 86, 82, 82, 79, 82, 86, -1],
      drive: 1,
    ),
    _Bar(
      bass: 39,
      chord: eb,
      lead: [91, 89, 87, 82, 87, 89, 91, 87],
      harmony: [87, 82, 82, 79, 82, 86, 87, 82],
      drive: 1,
    ),
    _Bar(
      bass: 41,
      chord: fM,
      lead: [89, 88, 86, 84, 81, 84, 89, 86],
      harmony: [84, 81, 81, 77, 77, 81, 84, 81],
      drive: 1,
    ),
    _Bar(
      bass: 38,
      chord: d7,
      lead: [86, -1, 84, 81, 78, 81, 84, 86],
      harmony: [81, -1, 78, 74, 74, 78, 81, 81],
      drive: 1,
      fillAtEnd: true,
    ),

    // B: laberinto de esmeralda Cm -> Bb -> Eb -> D7
    _Bar(bass: 48, chord: cm, lead: [84, -1, 87, 91, -1, 89, 87, 84], drive: 0),
    _Bar(bass: 46, chord: bb, lead: [82, -1, 86, 89, -1, 87, 86, 82], drive: 0),
    _Bar(bass: 39, chord: eb, lead: [87, -1, 86, 82, 79, 82, 86, 87], drive: 1),
    _Bar(bass: 38, chord: d7, lead: [86, -1, 84, 81, 78, 81, 86, 90], drive: 2, fillAtEnd: true),

    // B': simetría poligonal
    _Bar(bass: 43, chord: gm, lead: [91, 89, 86, 82, 86, 89, 91, 94], drive: 1),
    _Bar(bass: 41, chord: fM, lead: [93, 89, 86, 84, 81, 84, 89, 93], drive: 1),
    _Bar(bass: 39, chord: eb, lead: [91, -1, 87, 86, 82, 86, 87, 91], drive: 2),
    _Bar(bass: 38, chord: d7, lead: [90, -1, 86, 81, 86, 90, 93, 90], drive: 2, fillAtEnd: true),

    // C (1-4): clímax Teorema del Cristal
    _Bar(
      bass: 43,
      chord: gm,
      lead: [94, -1, 91, 89, 86, 89, 91, 94],
      harmony: [86, -1, 86, 82, 79, 82, 86, 91],
      drive: 2,
    ),
    _Bar(
      bass: 48,
      chord: cm,
      lead: [91, -1, 89, 87, 84, 87, 89, 91],
      harmony: [87, -1, 84, 84, 79, 84, 87, 87],
      drive: 2,
    ),
    _Bar(
      bass: 41,
      chord: fM,
      lead: [89, -1, 88, 84, 81, 84, 89, 93],
      harmony: [84, -1, 81, 81, 77, 81, 84, 89],
      drive: 2,
    ),
    _Bar(
      bass: 46,
      chord: bb,
      lead: [94, -1, 91, 89, 86, 82, 86, 89],
      harmony: [89, -1, 86, 86, 82, 77, 82, 86],
      drive: 2,
      fillAtEnd: true,
    ),

    // C (5-8): cierre y enlace D7 -> Gm (79)
    _Bar(
      bass: 39,
      chord: eb,
      lead: [91, 87, 82, 87, 91, 94, 91, 87],
      harmony: [87, 82, 79, 82, 87, 91, 87, 82],
      drive: 2,
    ),
    _Bar(
      bass: 48,
      chord: cm,
      lead: [89, -1, 87, 84, 79, 84, 87, 86],
      harmony: [84, -1, 84, 79, 75, 79, 84, 82],
      drive: 2,
    ),
    _Bar(
      bass: 41,
      chord: fM,
      lead: [84, 86, 89, 86, 84, 81, 77, 81],
      harmony: [81, 81, 84, 81, 77, 77, 72, 77],
      drive: 2,
    ),
    _Bar(
      bass: 38,
      chord: d7,
      lead: [82, -1, 81, 78, 74, 78, 81, 78],
      harmony: [78, -1, 74, 74, 69, 74, 78, 74],
      drive: 1,
      fillAtEnd: true,
    ),
  ];

  return _synthTrack(
    bpm: 148,
    bars: bars,
    voice: _LeadVoice.crystalBell,
    masterGain: 0.27,
    seed: 303,
  );
}

// ===========================================================================
// JEFE 4 (PRISMA-V · Sector Magenta) — 156 BPM, 24 compases (~36.9 s), Re menor
// Carácter: dramático estilo ZUNpet Touhou, turnaround A7 -> Dm
// ===========================================================================
Float64List _buildBoss4Track() {
  const dm = [50, 53, 57, 62];
  const bb = [46, 50, 53, 58];
  const cM = [48, 52, 55, 60];
  const a7 = [45, 49, 52, 57];
  const gm = [55, 58, 62, 67];
  const fM = [53, 57, 60, 65];
  const eb = [51, 55, 58, 63];

  const bars = <_Bar>[
    _Bar(bass: 38, chord: dm, lead: [74, -1, 81, 80, 81, 86, 85, 81], drive: 1),
    _Bar(bass: 46, chord: bb, lead: [82, -1, 81, 79, 77, 79, 81, 77], drive: 1),
    _Bar(bass: 48, chord: cM, lead: [79, -1, 84, 83, 84, 88, 86, 84], drive: 1),
    _Bar(bass: 45, chord: a7, lead: [81, -1, 79, 76, 73, 76, 81, 76], drive: 1, fillAtEnd: true),

    _Bar(
      bass: 38,
      chord: dm,
      lead: [86, 84, 81, 77, 81, 86, 89, -1],
      harmony: [81, 77, 74, 74, 77, 81, 86, -1],
      drive: 1,
    ),
    _Bar(
      bass: 46,
      chord: bb,
      lead: [89, 88, 86, 82, 81, 82, 86, 82],
      harmony: [82, 81, 79, 74, 77, 79, 82, 77],
      drive: 1,
    ),
    _Bar(
      bass: 48,
      chord: cM,
      lead: [88, 86, 84, 79, 84, 88, 91, -1],
      harmony: [84, 83, 79, 76, 79, 84, 86, -1],
      drive: 1,
    ),
    _Bar(
      bass: 45,
      chord: a7,
      lead: [88, -1, 85, 81, 79, 76, 73, 76],
      harmony: [81, -1, 79, 76, 73, 69, 69, 73],
      drive: 1,
      fillAtEnd: true,
    ),

    _Bar(bass: 43, chord: gm, lead: [79, -1, 82, 86, -1, 84, 82, 79], drive: 0),
    _Bar(bass: 38, chord: dm, lead: [81, -1, 86, 84, 81, 79, 77, 74], drive: 0),
    _Bar(bass: 39, chord: eb, lead: [82, -1, 87, 86, 82, 79, 82, 87], drive: 1),
    _Bar(bass: 45, chord: a7, lead: [85, -1, 81, 79, 76, 79, 81, 85], drive: 2, fillAtEnd: true),

    _Bar(bass: 41, chord: fM, lead: [84, -1, 81, 84, 89, 88, 86, 84], drive: 1),
    _Bar(bass: 48, chord: cM, lead: [86, -1, 84, 79, 84, 86, 88, -1], drive: 1),
    _Bar(bass: 46, chord: bb, lead: [89, 86, 82, 86, 89, 91, 89, 86], drive: 2),
    _Bar(bass: 45, chord: a7, lead: [88, -1, 85, 81, 85, 88, 93, -1], drive: 2, fillAtEnd: true),

    _Bar(
      bass: 38,
      chord: dm,
      lead: [93, -1, 89, 86, 89, 91, 93, -1],
      harmony: [86, -1, 86, 81, 81, 86, 89, -1],
      drive: 2,
    ),
    _Bar(
      bass: 46,
      chord: bb,
      lead: [91, -1, 89, 86, 82, 86, 89, 91],
      harmony: [86, -1, 82, 82, 77, 82, 86, 86],
      drive: 2,
    ),
    _Bar(
      bass: 48,
      chord: cM,
      lead: [88, -1, 84, 79, 84, 88, 91, 88],
      harmony: [84, -1, 79, 76, 79, 84, 86, 84],
      drive: 2,
    ),
    _Bar(
      bass: 41,
      chord: fM,
      lead: [89, -1, 86, 84, 81, -1, 77, 81],
      harmony: [84, -1, 81, 79, 77, -1, 72, 77],
      drive: 2,
      fillAtEnd: true,
    ),

    _Bar(
      bass: 43,
      chord: gm,
      lead: [86, 89, 91, 89, 86, 82, 86, -1],
      harmony: [82, 86, 86, 82, 79, 79, 82, -1],
      drive: 2,
    ),
    _Bar(
      bass: 48,
      chord: cM,
      lead: [88, -1, 84, 86, 88, 91, 88, 84],
      harmony: [84, -1, 79, 81, 84, 86, 84, 79],
      drive: 2,
    ),
    _Bar(
      bass: 46,
      chord: bb,
      lead: [86, 84, 82, 79, 77, 79, 82, 86],
      harmony: [82, 79, 77, 74, 74, 77, 79, 82],
      drive: 2,
    ),
    // Tono de enlace A7 -> Dm (74)
    _Bar(
      bass: 45,
      chord: a7,
      lead: [85, -1, 81, 79, 76, 73, 76, 73],
      harmony: [81, -1, 76, 73, 69, 69, 73, 69],
      drive: 1,
      fillAtEnd: true,
    ),
  ];

  return _synthTrack(
    bpm: 156,
    bars: bars,
    voice: _LeadVoice.zunBrass,
    masterGain: 0.28,
    seed: 404,
  );
}

// ===========================================================================
// JEFE 5 (SINGULAR-0 · Sector Violeta) — 160 BPM, 24 compases (~36.0 s), Si menor
// Carácter: espacial / gravitacional con timbre voidSynth, turnaround F#7 -> Bm
// ===========================================================================
Float64List _buildBoss5Track() {
  const bm = [59, 62, 66, 71];
  const gM = [55, 59, 62, 67];
  const aM = [57, 61, 64, 69];
  const fs7 = [54, 58, 61, 66];
  const em = [52, 55, 59, 64];
  const dM = [50, 54, 57, 62];
  const cM = [48, 52, 55, 60];

  const bars = <_Bar>[
    // A: tema espacial Bm -> G -> A -> F#7
    _Bar(bass: 47, chord: bm, lead: [71, -1, 78, 79, 78, 83, 81, 78], drive: 1),
    _Bar(bass: 43, chord: gM, lead: [79, -1, 78, 74, 71, 74, 79, 78], drive: 1),
    _Bar(bass: 45, chord: aM, lead: [76, -1, 81, 83, 81, 85, 83, 81], drive: 1),
    _Bar(bass: 42, chord: fs7, lead: [78, -1, 76, 73, 70, 73, 76, 73], drive: 1, fillAtEnd: true),

    // A': respuesta expansiva
    _Bar(
      bass: 47,
      chord: bm,
      lead: [83, 86, 90, 86, 83, 78, 83, -1],
      harmony: [78, 83, 83, 83, 78, 74, 78, -1],
      drive: 1,
    ),
    _Bar(
      bass: 43,
      chord: gM,
      lead: [86, 83, 79, 74, 79, 83, 86, 83],
      harmony: [79, 79, 74, 71, 74, 79, 83, 79],
      drive: 1,
    ),
    _Bar(
      bass: 45,
      chord: aM,
      lead: [88, 85, 81, 76, 81, 85, 88, -1],
      harmony: [81, 81, 76, 73, 76, 81, 85, -1],
      drive: 1,
    ),
    _Bar(
      bass: 42,
      chord: fs7,
      lead: [85, -1, 82, 78, 76, 73, 76, 78],
      harmony: [78, -1, 78, 73, 70, 70, 73, 73],
      drive: 1,
      fillAtEnd: true,
    ),

    // B: horizonte de eventos Em -> Bm -> C (napolitano) -> F#7
    _Bar(bass: 40, chord: em, lead: [76, -1, 79, 83, -1, 81, 79, 76], drive: 0),
    _Bar(bass: 47, chord: bm, lead: [78, -1, 83, 86, -1, 83, 81, 78], drive: 0),
    _Bar(bass: 36, chord: cM, lead: [79, -1, 84, 83, 79, 76, 79, 84], drive: 1),
    _Bar(bass: 42, chord: fs7, lead: [82, -1, 78, 76, 73, 76, 82, 85], drive: 2, fillAtEnd: true),

    // B': tensión orbital
    _Bar(bass: 38, chord: dM, lead: [86, -1, 85, 81, 86, 90, 88, 86], drive: 1),
    _Bar(bass: 45, chord: aM, lead: [85, -1, 81, 76, 81, 85, 88, -1], drive: 1),
    _Bar(bass: 43, chord: gM, lead: [86, 83, 79, 83, 86, 91, 88, 86], drive: 2),
    _Bar(bass: 42, chord: fs7, lead: [85, -1, 82, 78, 82, 85, 90, -1], drive: 2, fillAtEnd: true),

    // C (1-4): clímax Eclipse de Datos
    _Bar(
      bass: 47,
      chord: bm,
      lead: [90, -1, 86, 83, 86, 88, 90, -1],
      harmony: [83, -1, 83, 78, 78, 83, 86, -1],
      drive: 2,
    ),
    _Bar(
      bass: 43,
      chord: gM,
      lead: [88, -1, 86, 83, 79, 83, 86, 88],
      harmony: [83, -1, 79, 79, 74, 79, 83, 83],
      drive: 2,
    ),
    _Bar(
      bass: 45,
      chord: aM,
      lead: [85, -1, 81, 76, 81, 85, 88, 85],
      harmony: [81, -1, 76, 73, 76, 81, 85, 81],
      drive: 2,
    ),
    _Bar(
      bass: 38,
      chord: dM,
      lead: [86, -1, 83, 81, 78, -1, 74, 78],
      harmony: [81, -1, 78, 78, 74, -1, 69, 74],
      drive: 2,
      fillAtEnd: true,
    ),

    // C (5-8): colapso y enlace F#7 -> Bm (71)
    _Bar(
      bass: 40,
      chord: em,
      lead: [83, 86, 88, 86, 83, 79, 83, -1],
      harmony: [79, 83, 83, 79, 76, 76, 79, -1],
      drive: 2,
    ),
    _Bar(
      bass: 45,
      chord: aM,
      lead: [85, -1, 81, 83, 85, 88, 85, 81],
      harmony: [81, -1, 76, 78, 81, 85, 81, 76],
      drive: 2,
    ),
    _Bar(
      bass: 43,
      chord: gM,
      lead: [83, 81, 79, 76, 74, 76, 79, 83],
      harmony: [79, 76, 74, 71, 71, 74, 76, 79],
      drive: 2,
    ),
    _Bar(
      bass: 42,
      chord: fs7,
      lead: [82, -1, 78, 76, 73, 70, 73, 70],
      harmony: [78, -1, 73, 70, 66, 66, 70, 66],
      drive: 1,
      fillAtEnd: true,
    ),
  ];

  return _synthTrack(
    bpm: 160,
    bars: bars,
    voice: _LeadVoice.voidSynth,
    masterGain: 0.28,
    seed: 505,
  );
}

// ===========================================================================
// JEFE 6 FINAL (HYPERGRID-Ω · Núcleo) — 166 BPM, 28 compases (~40.5 s), Do menor
// Carácter: climático final hyperSaw, turnaround G7 -> Cm
// ===========================================================================
Float64List _buildBoss6Track() {
  const cm = [48, 51, 55, 60];
  const ab = [56, 60, 63, 68];
  const bb = [58, 62, 65, 70];
  const g7 = [55, 59, 62, 67];
  const fm = [53, 56, 60, 65];
  const eb = [51, 55, 58, 63];
  const db = [49, 53, 56, 61];

  const bars = <_Bar>[
    _Bar(bass: 36, chord: cm, lead: [72, -1, 75, -1, 79, -1, 84, 79], drive: 0),
    _Bar(bass: 44, chord: ab, lead: [75, -1, 79, -1, 84, -1, 87, 84], drive: 0),
    _Bar(bass: 41, chord: fm, lead: [77, -1, 80, -1, 84, -1, 89, 84], drive: 1),
    _Bar(bass: 43, chord: g7, lead: [79, 83, 86, 89, 91, 89, 86, 83], drive: 1, fillAtEnd: true),

    _Bar(bass: 36, chord: cm, lead: [84, -1, 83, 84, 87, 86, 84, 79], drive: 2),
    _Bar(bass: 44, chord: ab, lead: [87, -1, 86, 84, 80, 84, 87, 84], drive: 2),
    _Bar(bass: 46, chord: bb, lead: [86, -1, 84, 82, 86, 89, 87, 86], drive: 2),
    _Bar(bass: 43, chord: g7, lead: [83, -1, 79, 83, 86, 89, 86, 83], drive: 2, fillAtEnd: true),

    _Bar(
      bass: 36,
      chord: cm,
      lead: [84, 87, 91, 89, 87, 84, 87, 91],
      harmony: [79, 84, 87, 84, 84, 79, 84, 87],
      drive: 2,
    ),
    _Bar(
      bass: 44,
      chord: ab,
      lead: [92, -1, 91, 87, 84, 87, 91, 87],
      harmony: [87, -1, 84, 80, 80, 84, 87, 84],
      drive: 2,
    ),
    _Bar(
      bass: 41,
      chord: fm,
      lead: [89, 87, 84, 80, 84, 89, 92, 89],
      harmony: [84, 80, 77, 77, 80, 84, 89, 84],
      drive: 2,
    ),
    _Bar(
      bass: 43,
      chord: g7,
      lead: [91, -1, 89, 86, 83, -1, 79, 83],
      harmony: [86, -1, 83, 79, 79, -1, 74, 79],
      drive: 2,
      fillAtEnd: true,
    ),

    _Bar(bass: 41, chord: fm, lead: [80, -1, 84, 87, -1, 85, 84, 80], drive: 1),
    _Bar(bass: 39, chord: eb, lead: [79, -1, 82, 87, -1, 86, 82, 79], drive: 1),
    _Bar(bass: 37, chord: db, lead: [80, -1, 85, 89, -1, 85, 80, 77], drive: 1),
    _Bar(bass: 43, chord: g7, lead: [79, -1, 83, 86, 89, 86, 83, 79], drive: 2, fillAtEnd: true),

    _Bar(bass: 44, chord: ab, lead: [84, -1, 87, 91, 87, 84, 80, 84], drive: 1),
    _Bar(bass: 46, chord: bb, lead: [86, -1, 89, 92, 89, 86, 82, 86], drive: 1),
    _Bar(bass: 36, chord: cm, lead: [87, 89, 91, 87, 84, 87, 91, 94], drive: 2),
    _Bar(bass: 43, chord: g7, lead: [95, -1, 91, 89, 86, 89, 91, 95], drive: 2, fillAtEnd: true),

    _Bar(
      bass: 36,
      chord: cm,
      lead: [96, -1, 95, 91, 87, 91, 96, -1],
      harmony: [91, -1, 87, 84, 84, 87, 91, -1],
      drive: 2,
    ),
    _Bar(
      bass: 44,
      chord: ab,
      lead: [92, -1, 91, 87, 84, 87, 92, 91],
      harmony: [87, -1, 84, 80, 80, 84, 87, 87],
      drive: 2,
    ),
    _Bar(
      bass: 46,
      chord: bb,
      lead: [94, -1, 91, 89, 86, 89, 94, 91],
      harmony: [89, -1, 86, 82, 82, 86, 89, 86],
      drive: 2,
    ),
    _Bar(
      bass: 39,
      chord: eb,
      lead: [91, -1, 87, 86, 82, -1, 79, 82],
      harmony: [87, -1, 82, 79, 79, -1, 75, 79],
      drive: 2,
      fillAtEnd: true,
    ),

    _Bar(
      bass: 41,
      chord: fm,
      lead: [89, 91, 92, 89, 84, 89, 92, -1],
      harmony: [84, 87, 89, 84, 80, 84, 89, -1],
      drive: 2,
    ),
    _Bar(
      bass: 36,
      chord: cm,
      lead: [91, -1, 87, 84, 87, 91, 96, 91],
      harmony: [87, -1, 84, 79, 84, 87, 91, 87],
      drive: 2,
    ),
    _Bar(
      bass: 44,
      chord: ab,
      lead: [87, 84, 80, 84, 87, 91, 87, 84],
      harmony: [84, 80, 75, 80, 84, 87, 84, 80],
      drive: 2,
    ),
    // Tono de enlace dominante G7 -> Cm (72) sin silencio al final
    _Bar(
      bass: 43,
      chord: g7,
      lead: [83, -1, 79, 77, 74, 71, 74, 71],
      harmony: [79, -1, 74, 74, 71, 67, 71, 67],
      drive: 1,
      fillAtEnd: true,
    ),
  ];

  return _synthTrack(
    bpm: 166,
    bars: bars,
    voice: _LeadVoice.hyperSaw,
    masterGain: 0.29,
    seed: 606,
  );
}

// ===========================================================================
// Motor de síntesis polifónica con bucle continuo (wrap-around crossfade)
// ===========================================================================
Float64List _synthTrack({
  required double bpm,
  required List<_Bar> bars,
  required _LeadVoice voice,
  required double masterGain,
  required int seed,
}) {
  final samplesPerBeat = _sampleRate * (60.0 / bpm);
  // Compás de longitud entera exacta para que el bucle wrap-around no desfase muestras.
  final samplesPerBarInt = (samplesPerBeat * 4.0).round();
  final samplesPerBar = samplesPerBarInt.toDouble();
  final totalSamples = bars.length * samplesPerBarInt;
  const crossfadeLen = 440; // ~20 ms a 22050 Hz

  // 1 compás de calentamiento previo + pista completa + continuación del compás 1
  final sequence = <_Bar>[bars.last, ...bars, bars.first];
  final warmupSamples = samplesPerBarInt;
  final rawTotal = warmupSamples + totalSamples + crossfadeLen;
  final rawBuf = Float64List(rawTotal);

  final rng = math.Random(seed);

  double leadPhase = 0;
  double leadDetunePhase = 0;
  double harmPhase = 0;
  double arpPhase = 0;
  double bassPhase = 0;
  double subPhase = 0;

  int activeLeadMidi = 0;
  int lastLeadStepGlobal = -1;
  double leadNoteAge = 0;

  int activeHarmMidi = 0;
  int lastHarmStepGlobal = -1;
  double harmNoteAge = 0;

  const arpOrder = [0, 1, 2, 3, 2, 1, 0, 2, 1, 2, 3, 2, 3, 2, 1, 0];

  for (int i = 0; i < rawTotal; i++) {
    final seqBarIdx =
        ((i / samplesPerBar).floor()).clamp(0, sequence.length - 1);
    final bar = sequence[seqBarIdx];
    final barPos = (i - seqBarIdx * samplesPerBar) / samplesPerBar;
    final beatInBar = barPos * 4.0;
    final eighthInBar = (barPos * 8.0).floor().clamp(0, 7);
    final sixteenthInBar = (barPos * 16.0).floor().clamp(0, 15);
    final sixteenthFrac = (barPos * 16.0) - sixteenthInBar;

    // 1) Melodía principal con ligaduras (-1) y silencios (0)
    final leadStepGlobal = seqBarIdx * 8 + eighthInBar;
    if (leadStepGlobal != lastLeadStepGlobal) {
      lastLeadStepGlobal = leadStepGlobal;
      final val = bar.lead[eighthInBar];
      if (val == 0) {
        activeLeadMidi = 0;
      } else if (val > 0) {
        activeLeadMidi = val;
        leadNoteAge = 0;
      }
    }
    leadNoteAge += 1.0 / _sampleRate;

    double leadSample = 0.0;
    if (activeLeadMidi > 0) {
      final vib = leadNoteAge > 0.14
          ? math.sin(leadNoteAge * 2 * math.pi * 5.6) * 0.0045
          : 0.0;
      final hz = _midiToHz(activeLeadMidi) * (1.0 + vib);
      leadPhase += hz / _sampleRate;
      leadDetunePhase += (hz * 1.005) / _sampleRate;
      final attackSec = switch (voice) {
        _LeadVoice.kotoPluck => 0.004,
        _LeadVoice.mysticFlute => 0.032,
        _ => 0.014,
      };
      final attack = (leadNoteAge / attackSec).clamp(0.0, 1.0);
      final decay = switch (voice) {
        _LeadVoice.kotoPluck => math.exp(-leadNoteAge * 5.0).clamp(0.12, 1.0),
        _LeadVoice.mysticFlute => math.exp(-leadNoteAge * 1.4).clamp(0.45, 1.0),
        _ => math.exp(-leadNoteAge * 2.1).clamp(0.32, 1.0),
      };
      final raw = switch (voice) {
        _LeadVoice.synthPad =>
          _osc(_Wave.triangle, leadPhase) * 0.58 +
              _osc(_Wave.saw, leadDetunePhase) * 0.25 +
              _osc(_Wave.sine, leadPhase * 2.0) * 0.17,
        _LeadVoice.chiptuneBright =>
          _osc(_Wave.square, leadPhase) * 0.52 +
              _osc(_Wave.triangle, leadPhase * 2.0) * 0.28 +
              _osc(_Wave.saw, leadDetunePhase) * 0.20,
        _LeadVoice.crystalBell =>
          _osc(_Wave.sine, leadPhase) * 0.45 +
              _osc(_Wave.triangle, leadPhase * 2.0) * 0.33 +
              _osc(_Wave.sine, leadDetunePhase * 3.0) * 0.22,
        _LeadVoice.zunBrass =>
          _osc(_Wave.saw, leadPhase) * 0.48 +
              _osc(_Wave.square, leadDetunePhase) * 0.34 +
              _osc(_Wave.saw, leadPhase * 2.0) * 0.18,
        _LeadVoice.voidSynth =>
          _osc(_Wave.saw, leadPhase) * 0.40 +
              _osc(_Wave.triangle, leadDetunePhase) * 0.38 +
              _osc(_Wave.sine, leadPhase * 0.5) * 0.22,
        _LeadVoice.hyperSaw =>
          _osc(_Wave.saw, leadPhase) * 0.45 +
              _osc(_Wave.saw, leadDetunePhase) * 0.35 +
              _osc(_Wave.square, leadPhase * 0.5) * 0.20,
        _LeadVoice.kotoPluck =>
          _osc(_Wave.triangle, leadPhase) * 0.44 +
              _osc(_Wave.saw, leadDetunePhase) * 0.28 +
              _osc(_Wave.sine, leadPhase * 2.0) * 0.18 +
              _osc(_Wave.sine, leadPhase * 3.0) * 0.10,
        _LeadVoice.mysticFlute =>
          _osc(_Wave.sine, leadPhase) * 0.56 +
              _osc(_Wave.triangle, leadDetunePhase) * 0.24 +
              _osc(_Wave.sine, leadPhase * 2.0) * 0.15 +
              _osc(_Wave.sine, leadPhase * 3.0) * 0.05,
      };
      leadSample = raw * 0.38 * attack * decay;
    }

    // 2) Contramelodía / armonía
    final harmList = bar.harmony;
    final harmStepGlobal = seqBarIdx * 8 + eighthInBar;
    if (harmStepGlobal != lastHarmStepGlobal) {
      lastHarmStepGlobal = harmStepGlobal;
      if (harmList == null) {
        activeHarmMidi = 0;
      } else {
        final hv = harmList[eighthInBar];
        if (hv == 0) {
          activeHarmMidi = 0;
        } else if (hv > 0) {
          activeHarmMidi = hv;
          harmNoteAge = 0;
        }
      }
    }
    harmNoteAge += 1.0 / _sampleRate;

    double harmSample = 0.0;
    if (activeHarmMidi > 0) {
      final hz = _midiToHz(activeHarmMidi);
      harmPhase += hz / _sampleRate;
      final attack = (harmNoteAge / 0.015).clamp(0.0, 1.0);
      final decay = math.exp(-harmNoteAge * 2.4).clamp(0.28, 1.0);
      harmSample = (_osc(_Wave.triangle, harmPhase) * 0.65 +
              _osc(_Wave.square, harmPhase) * 0.35) *
          0.20 *
          attack *
          decay;
    }

    // 3) Arpegio de semicorcheas
    final arpIdx = arpOrder[sixteenthInBar] % bar.chord.length;
    final arpHz = _midiToHz(bar.chord[arpIdx]);
    arpPhase += arpHz / _sampleRate;
    final arpEnv = (1.0 - sixteenthFrac * 0.78) *
        (sixteenthFrac < 0.08 ? sixteenthFrac / 0.08 : 1.0);
    final arpGain = switch (bar.drive) {
      0 => 0.11,
      1 => 0.16,
      _ => 0.20,
    };
    final arpSample = (_osc(_Wave.triangle, arpPhase) * 0.65 +
            _osc(_Wave.square, arpPhase) * 0.35) *
        arpGain *
        arpEnv;

    // 4) Bajo dinámico con octavas
    final octaveJump = (bar.drive >= 2 && sixteenthInBar.isOdd) ||
        (bar.drive == 1 && (sixteenthInBar % 4 == 2));
    final bassMidi = bar.bass + (octaveJump ? 12 : 0);
    final bassHz = _midiToHz(bassMidi);
    bassPhase += bassHz / _sampleRate;
    subPhase += _midiToHz(bar.bass - 12) / _sampleRate;
    final bassEnv = 0.72 + 0.28 * (1.0 - sixteenthFrac);
    final bassSample = (_osc(_Wave.triangle, bassPhase) * 0.34 +
            _osc(_Wave.saw, bassPhase) * 0.14 +
            _osc(_Wave.sine, subPhase) * 0.26) *
        bassEnv;

    // 5) Percusión
    final beatFrac = beatInBar - beatInBar.floor();
    final beatIndex = beatInBar.floor();
    final isFillZone = bar.fillAtEnd && sixteenthInBar >= 12;

    double drumSample = 0.0;
    if (bar.drive >= 1 || beatIndex == 0 || beatIndex == 2) {
      if (beatFrac < 0.18) {
        final kEnv = math.pow(1.0 - beatFrac / 0.18, 2.2).toDouble();
        final kLevel = bar.drive == 0 ? 0.26 : 0.42;
        drumSample +=
            math.sin((125.0 - 82.0 * (beatFrac / 0.18)) * beatFrac * math.pi * 2) *
                kLevel *
                kEnv;
      }
    }

    final snareTrigger = (bar.drive >= 1 &&
            (beatIndex == 1 || beatIndex == 3) &&
            beatFrac < 0.16) ||
        (isFillZone && sixteenthFrac < 0.75);
    if (snareTrigger) {
      final sFrac = isFillZone ? sixteenthFrac : (beatFrac / 0.16);
      final sEnv = math.pow(1.0 - sFrac.clamp(0.0, 1.0), 2.0).toDouble();
      final noise = rng.nextDouble() * 2 - 1;
      final body = math.sin(185.0 * sFrac * math.pi * 2) * 0.35;
      drumSample += (noise * 0.65 + body) * (isFillZone ? 0.28 : 0.24) * sEnv;
    }

    if (bar.drive >= 1 &&
        sixteenthFrac < 0.35 &&
        (bar.drive == 2 || sixteenthInBar.isOdd)) {
      final hEnv = 1.0 - (sixteenthFrac / 0.35);
      final hatLevel = sixteenthInBar % 4 == 2 ? 0.12 : 0.07;
      drumSample += (rng.nextDouble() * 2 - 1) * hatLevel * hEnv;
    }

    final rawMix =
        (leadSample + harmSample + arpSample + bassSample + drumSample) *
            masterGain *
            1.55;
    rawBuf[i] = (rawMix / (1.0 + rawMix.abs() * 0.45)).clamp(-0.96, 0.96);
  }

  // Extraer el cuerpo principal tras el compás de calentamiento y empalmar
  // el inicio con la continuación directa del final (wrap-around crossfade).
  final out = Float64List(totalSamples);
  for (int i = 0; i < totalSamples; i++) {
    out[i] = rawBuf[warmupSamples + i];
  }
  for (int i = 0; i < crossfadeLen; i++) {
    final t = i / crossfadeLen;
    final tail = rawBuf[warmupSamples + totalSamples + i];
    out[i] = (out[i] * t + tail * (1.0 - t)).clamp(-0.96, 0.96);
  }
  // Micro-suavizado de 2 ms en la costura (final -> inicio) para absorber flancos de saw
  const seamLen = 44;
  final bridgeTarget = (out[totalSamples - 1 - seamLen] + out[0]) * 0.5;
  for (int k = 0; k < seamLen; k++) {
    final u = (k + 1) / (seamLen + 1);
    final idx = totalSamples - seamLen + k;
    out[idx] = out[idx] * (1.0 - u) + bridgeTarget * u;
  }
  for (int k = 0; k < seamLen; k++) {
    final u = (k + 1) / (seamLen + 1);
    out[k] = bridgeTarget * (1.0 - u) + out[k] * u;
  }

  return out;
}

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
