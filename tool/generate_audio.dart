import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'audio/dsp_utils.dart';
import 'audio/midi_writer.dart';
import 'audio/sfx_generator.dart';

/// Generador reproducible de audio estilo Touhou (PC-98 / era Windows temprana) (MNT-19).
///
/// Produce:
/// - 10 SFX en `assets/audio/` a 44.1 kHz, mono, 16-bit PCM (ADSR + Biquad + pitch drop).
/// - 13 pistas BGM en `assets/audio/` a 22.05 kHz, mono, 16-bit PCM con bucle continuo sin salto.
/// - 14 archivos MIDI en `tools/audio/midi/`, incluyendo `boss_theme_base.mid` (172 BPM).
void main() {
  for (final dirPath in const [
    'assets/audio',
    'tools/audio/midi',
    'tools/audio/soundfonts',
  ]) {
    final d = Directory(dirPath);
    if (!d.existsSync()) {
      d.createSync(recursive: true);
    }
  }

  final sfxPaths = generateAllSfx(outputDir: 'assets/audio');
  final specs = _buildAllTrackSpecs();
  final bgmPaths = <String>[];
  final midiPaths = <String>[];

  for (final spec in specs) {
    final wavSamples = _renderTouhouBgm(spec);
    final wavPath = 'assets/audio/${spec.filename}.wav';
    writeWav(wavPath, wavSamples, sampleRate: bgmSampleRate);
    bgmPaths.add(wavPath);

    final midPath = 'tools/audio/midi/${spec.filename}.mid';
    _exportTrackMidi(spec, midPath);
    midiPaths.add(midPath);
  }

  // Tema base solicitado explícitamente: 172 BPM, menor armónica barroca,
  // 4 compases de intro + 16 compases de loop principal (20 compases).
  final bossBaseSpec = _buildBossThemeBaseSpec();
  const bossBaseMidiPath = 'tools/audio/midi/boss_theme_base.mid';
  _exportTrackMidi(bossBaseSpec, bossBaseMidiPath, forceTrumpetProgram: true);
  midiPaths.add(bossBaseMidiPath);

  stdout.writeln('=== PIPELINE DE AUDIO TOUHOU COMPLETADO ===');
  stdout.writeln('SFX generados (${sfxPaths.length}, 44.1 kHz PCM 16-bit):');
  for (final p in sfxPaths) {
    stdout.writeln('  - ${File(p).absolute.path}');
  }
  stdout.writeln('BGM generados (${bgmPaths.length}, 22.05 kHz bucle continuo):');
  for (final p in bgmPaths) {
    stdout.writeln('  - ${File(p).absolute.path}');
  }
  stdout.writeln('MIDI generados (${midiPaths.length}, SMF Tipo 1):');
  for (final p in midiPaths) {
    stdout.writeln('  - ${File(p).absolute.path}');
  }
}

enum _TouhouLeadVoice {
  zunTrumpet(midiProgram: 56),
  baroqueLead(midiProgram: 80),
  kotoPluck(midiProgram: 107),
  mysticFlute(midiProgram: 73),
  crystalBell(midiProgram: 14),
  hyperBrass(midiProgram: 62);

  const _TouhouLeadVoice({required this.midiProgram});
  final int midiProgram;
}

class _Bar {
  const _Bar({
    required this.bass,
    required this.chord,
    required this.lead,
    this.harmony,
    this.drive = 2,
    this.fillAtEnd = false,
  });

  final int bass;
  final List<int> chord;
  final List<int> lead; // 8 pasos por compás (corcheas): >0 nota, -1 sostener, 0 silencio
  final List<int>? harmony;
  final int drive; // 0 = intro suave, 1 = groove medio, 2 = clímax danmaku
  final bool fillAtEnd;
}

class _TrackSpec {
  const _TrackSpec({
    required this.filename,
    required this.title,
    required this.bpm,
    required this.voice,
    required this.bars,
    this.masterGain = 0.72,
  });

  final String filename;
  final String title;
  final double bpm;
  final _TouhouLeadVoice voice;
  final List<_Bar> bars;
  final double masterGain;
}

const List<int> _arpOrder = [0, 1, 2, 3, 2, 1, 3, 2, 0, 2, 1, 3, 2, 3, 1, 2];

List<_TrackSpec> _buildAllTrackSpecs() => [
      _buildMenuSpec(),
      _buildStage1Spec(),
      _buildStage2Spec(),
      _buildStage3Spec(),
      _buildStage4Spec(),
      _buildStage5Spec(),
      _buildStage6Spec(),
      _buildBoss1Spec(),
      _buildBoss2Spec(),
      _buildBoss3Spec(),
      _buildBoss4Spec(),
      _buildBoss5Spec(),
      _buildBoss6Spec(),
    ];

// ===========================================================================
// 1) MENU — 122 BPM, 16 compases (~31.48 s), La menor armónica
// ===========================================================================
_TrackSpec _buildMenuSpec() {
  const am = [57, 60, 64, 69];
  const fM = [53, 57, 60, 65];
  const dm = [50, 53, 57, 62];
  const gM = [55, 59, 62, 67];
  const cM = [60, 64, 67, 72];
  const e7 = [52, 56, 59, 64]; // E - G# - B - D (sensible G#)

  const bars = <_Bar>[
    // Intro mística de santuario (4 compases)
    _Bar(bass: 45, chord: am, lead: [69, -1, 72, 76, -1, 74, 72, 71], drive: 0),
    _Bar(bass: 41, chord: fM, lead: [69, -1, 72, 74, -1, 72, 69, 68], drive: 0),
    _Bar(bass: 50, chord: dm, lead: [69, 72, 74, 77, -1, 76, 74, 72], drive: 0),
    _Bar(bass: 40, chord: e7, lead: [71, -1, 68, 69, 71, 74, 76, 79], drive: 0, fillAtEnd: true),

    // Tema A (La menor armónica con flauta y arpegios de piano)
    _Bar(bass: 45, chord: am, lead: [81, -1, 79, 76, 74, 76, 72, -1], harmony: [69, -1, 72, 72, 69, 72, 69, -1], drive: 1),
    _Bar(bass: 41, chord: fM, lead: [77, -1, 76, 74, 72, 74, 76, -1], harmony: [69, -1, 69, 69, 65, 69, 72, -1], drive: 1),
    _Bar(bass: 48, chord: cM, lead: [79, -1, 76, 72, 74, 76, 79, 81], harmony: [72, -1, 72, 67, 67, 72, 72, 76], drive: 1),
    _Bar(bass: 43, chord: gM, lead: [79, 76, 74, 72, 74, 71, 67, 68], harmony: [71, 71, 67, 67, 67, 67, 62, 64], drive: 1, fillAtEnd: true),

    // Clímax barroco
    _Bar(bass: 45, chord: am, lead: [81, 80, 81, 84, -1, 83, 81, 76], harmony: [76, 76, 76, 79, -1, 79, 76, 72], drive: 2),
    _Bar(bass: 50, chord: dm, lead: [77, -1, 81, 80, 81, 77, 74, -1], harmony: [69, -1, 74, 72, 74, 69, 69, -1], drive: 2),
    _Bar(bass: 43, chord: gM, lead: [79, -1, 83, 81, 79, 76, 74, 72], harmony: [71, -1, 74, 74, 71, 67, 67, 67], drive: 2),
    _Bar(bass: 48, chord: cM, lead: [76, -1, 79, 76, 74, 72, 71, 69], harmony: [72, -1, 72, 72, 67, 67, 67, 64], drive: 2),

    // Cadencia dominante E7 -> Am
    _Bar(bass: 41, chord: fM, lead: [72, 74, 76, 77, 81, -1, 77, 76], harmony: [69, 69, 72, 72, 77, -1, 72, 72], drive: 2),
    _Bar(bass: 50, chord: dm, lead: [74, 72, 74, 77, 76, 74, 72, 71], harmony: [69, 69, 69, 74, 72, 69, 69, 68], drive: 2),
    _Bar(bass: 40, chord: e7, lead: [68, 71, 74, 76, 80, 76, 74, 71], harmony: [64, 68, 71, 71, 76, 71, 68, 64], drive: 2),
    _Bar(bass: 40, chord: e7, lead: [76, 74, 71, 68, 69, 71, 74, 76], harmony: [71, 68, 64, 64, 64, 68, 71, 71], drive: 1, fillAtEnd: true),
  ];

  return const _TrackSpec(
    filename: 'bgm_menu',
    title: 'Shrine of Scarlet Moonlight',
    bpm: 122,
    voice: _TouhouLeadVoice.mysticFlute,
    bars: bars,
    masterGain: 0.66,
  );
}

// ===========================================================================
// 2) STAGE 1 (ACTO I TORII) — 142 BPM, 20 compases (~33.8 s), Re menor armónica
// ===========================================================================
_TrackSpec _buildStage1Spec() {
  const dm = [50, 53, 57, 62];
  const bb = [46, 50, 53, 58];
  const cM = [48, 52, 55, 60];
  const fM = [53, 57, 60, 65];
  const gm = [43, 46, 50, 55];
  const a7 = [45, 49, 52, 55]; // A - C# - E - G

  const bars = <_Bar>[
    _Bar(bass: 50, chord: dm, lead: [69, -1, 74, 76, 77, -1, 76, 74], drive: 1),
    _Bar(bass: 46, chord: bb, lead: [74, -1, 70, 69, 70, 74, 77, -1], drive: 1),
    _Bar(bass: 48, chord: cM, lead: [76, -1, 72, 74, 76, 79, 76, 72], drive: 1),
    _Bar(bass: 45, chord: a7, lead: [73, -1, 69, 73, 76, -1, 73, 76], drive: 1, fillAtEnd: true),

    _Bar(bass: 50, chord: dm, lead: [81, -1, 77, 76, 74, 76, 77, 81], harmony: [74, -1, 74, 72, 69, 72, 74, 77], drive: 2),
    _Bar(bass: 46, chord: bb, lead: [82, -1, 81, 77, 74, 77, 81, -1], harmony: [74, -1, 74, 70, 70, 74, 77, -1], drive: 2),
    _Bar(bass: 48, chord: cM, lead: [79, -1, 76, 74, 72, 74, 76, 79], harmony: [72, -1, 72, 67, 67, 72, 72, 76], drive: 2),
    _Bar(bass: 53, chord: fM, lead: [81, 79, 77, 76, 77, -1, 74, 72], harmony: [77, 76, 72, 72, 72, -1, 69, 69], drive: 2, fillAtEnd: true),

    _Bar(bass: 43, chord: gm, lead: [79, -1, 74, 77, 79, 82, 81, 79], harmony: [70, -1, 70, 74, 74, 79, 77, 74], drive: 2),
    _Bar(bass: 50, chord: dm, lead: [77, -1, 74, 76, 77, 81, 79, 77], harmony: [74, -1, 69, 72, 74, 77, 74, 74], drive: 2),
    _Bar(bass: 45, chord: a7, lead: [76, -1, 73, 76, 79, 76, 73, 69], harmony: [69, -1, 69, 73, 76, 73, 69, 64], drive: 2),
    _Bar(bass: 50, chord: dm, lead: [74, -1, 69, 74, 77, 76, 74, -1], harmony: [69, -1, 65, 69, 74, 72, 69, -1], drive: 2, fillAtEnd: true),

    // Puente melódico
    _Bar(bass: 46, chord: bb, lead: [74, 77, 82, -1, 81, 77, 74, 70], drive: 1),
    _Bar(bass: 48, chord: cM, lead: [72, 76, 79, -1, 76, 74, 72, 69], drive: 1),
    _Bar(bass: 43, chord: gm, lead: [70, 74, 79, -1, 77, 74, 70, 69], drive: 1),
    _Bar(bass: 45, chord: a7, lead: [69, 73, 76, 79, 81, 79, 76, 73], drive: 2, fillAtEnd: true),

    // Regreso enérgico hacia Dm del compás 1
    _Bar(bass: 50, chord: dm, lead: [81, 82, 81, 77, 74, 77, 81, 86], harmony: [74, 74, 74, 74, 69, 74, 77, 81], drive: 2),
    _Bar(bass: 43, chord: gm, lead: [82, -1, 81, 79, 77, 79, 81, 82], harmony: [74, -1, 74, 74, 70, 74, 74, 79], drive: 2),
    _Bar(bass: 45, chord: a7, lead: [81, -1, 79, 76, 73, 76, 79, 81], harmony: [76, -1, 73, 73, 69, 73, 76, 76], drive: 2),
    _Bar(bass: 45, chord: a7, lead: [79, 76, 73, 69, 73, 76, 73, 69], drive: 2, fillAtEnd: true),
  ];

  return const _TrackSpec(
    filename: 'bgm_stage_1',
    title: 'Twilight Over the Vermilion Torii',
    bpm: 142,
    voice: _TouhouLeadVoice.kotoPluck,
    bars: bars,
    masterGain: 0.70,
  );
}

// ===========================================================================
// 3) STAGE 2 (ACTO II LINTERNA) — 146 BPM, 20 compases (~32.88 s), Mi menor armónica
// ===========================================================================
_TrackSpec _buildStage2Spec() {
  const em = [52, 55, 59, 64];
  const cM = [48, 52, 55, 60];
  const am = [45, 48, 52, 57];
  const dM = [50, 54, 57, 62];
  const gM = [43, 47, 50, 55];
  const b7 = [47, 51, 54, 57]; // B - D# - F# - A

  const bars = <_Bar>[
    _Bar(bass: 52, chord: em, lead: [76, -1, 79, 78, 76, 74, 71, -1], drive: 1),
    _Bar(bass: 48, chord: cM, lead: [72, -1, 76, 79, 76, 74, 72, 71], drive: 1),
    _Bar(bass: 45, chord: am, lead: [69, 72, 76, 79, 76, 72, 71, 69], drive: 1),
    _Bar(bass: 47, chord: b7, lead: [71, -1, 75, 78, 83, -1, 78, 75], drive: 1, fillAtEnd: true),

    _Bar(bass: 52, chord: em, lead: [83, -1, 79, 78, 76, 78, 79, 83], harmony: [76, -1, 76, 74, 71, 74, 76, 79], drive: 2),
    _Bar(bass: 50, chord: dM, lead: [81, -1, 78, 76, 74, 76, 78, 81], harmony: [74, -1, 74, 72, 69, 72, 74, 78], drive: 2),
    _Bar(bass: 48, chord: cM, lead: [79, -1, 76, 74, 72, 74, 76, 79], harmony: [72, -1, 72, 71, 67, 71, 72, 76], drive: 2),
    _Bar(bass: 47, chord: b7, lead: [78, 79, 78, 75, 71, -1, 75, 78], harmony: [71, 71, 71, 71, 66, -1, 71, 75], drive: 2, fillAtEnd: true),

    _Bar(bass: 43, chord: gM, lead: [79, 81, 83, -1, 81, 79, 76, 74], harmony: [71, 74, 79, -1, 74, 71, 71, 67], drive: 2),
    _Bar(bass: 45, chord: am, lead: [76, -1, 81, 79, 76, 72, 69, 72], harmony: [69, -1, 76, 72, 69, 69, 64, 69], drive: 2),
    _Bar(bass: 47, chord: b7, lead: [75, 78, 83, 81, 78, 75, 71, 75], harmony: [71, 71, 78, 75, 71, 71, 66, 71], drive: 2),
    _Bar(bass: 52, chord: em, lead: [76, -1, 79, 78, 76, -1, 71, 72], harmony: [71, -1, 76, 74, 71, -1, 67, 67], drive: 2, fillAtEnd: true),

    _Bar(bass: 48, chord: cM, lead: [76, 79, 84, -1, 83, 79, 76, 72], drive: 1),
    _Bar(bass: 45, chord: am, lead: [76, 81, 84, -1, 81, 76, 72, 69], drive: 1),
    _Bar(bass: 50, chord: dM, lead: [74, 78, 81, 86, 81, 78, 74, 72], drive: 2),
    _Bar(bass: 47, chord: b7, lead: [71, 75, 78, 81, 83, 81, 78, 75], drive: 2, fillAtEnd: true),

    _Bar(bass: 52, chord: em, lead: [88, -1, 84, 83, 79, 78, 76, 79], harmony: [79, -1, 79, 76, 76, 74, 71, 76], drive: 2),
    _Bar(bass: 45, chord: am, lead: [84, -1, 83, 81, 79, 76, 72, 76], harmony: [76, -1, 76, 76, 72, 69, 69, 72], drive: 2),
    _Bar(bass: 47, chord: b7, lead: [83, 81, 79, 78, 75, 78, 81, 83], harmony: [78, 75, 75, 71, 71, 75, 78, 78], drive: 2),
    _Bar(bass: 47, chord: b7, lead: [79, 78, 75, 71, 75, 78, 75, 71], drive: 2, fillAtEnd: true),
  ];

  return const _TrackSpec(
    filename: 'bgm_stage_2',
    title: 'Lantern Path of Floating Embers',
    bpm: 146,
    voice: _TouhouLeadVoice.zunTrumpet,
    bars: bars,
    masterGain: 0.70,
  );
}

// ===========================================================================
// 4) STAGE 3 (ACTO III BAMBÚ) — 150 BPM, 20 compases (~32.00 s), Fa# menor melódica
// ===========================================================================
_TrackSpec _buildStage3Spec() {
  const fsm = [54, 57, 61, 66];
  const dM = [50, 54, 57, 62];
  const eM = [52, 56, 59, 64];
  const bm = [47, 50, 54, 59];
  const aM = [45, 49, 52, 57];
  const cs7 = [49, 53, 56, 59]; // C# - F(E#) - G# - B

  const bars = <_Bar>[
    _Bar(bass: 54, chord: fsm, lead: [73, -1, 78, 80, 81, -1, 80, 78], drive: 1),
    _Bar(bass: 50, chord: dM, lead: [78, -1, 74, 73, 74, 78, 81, -1], drive: 1),
    _Bar(bass: 52, chord: eM, lead: [80, -1, 76, 74, 76, 80, 83, -1], drive: 1),
    _Bar(bass: 49, chord: cs7, lead: [77, -1, 73, 77, 80, 77, 73, 71], drive: 1, fillAtEnd: true),

    _Bar(bass: 54, chord: fsm, lead: [85, -1, 81, 80, 78, 80, 81, 85], harmony: [78, -1, 78, 76, 73, 76, 78, 81], drive: 2),
    _Bar(bass: 47, chord: bm, lead: [83, -1, 81, 78, 74, 78, 81, -1], harmony: [74, -1, 74, 74, 71, 74, 78, -1], drive: 2),
    _Bar(bass: 52, chord: eM, lead: [83, 81, 80, 78, 76, 78, 80, 83], harmony: [76, 76, 76, 74, 71, 74, 76, 79], drive: 2),
    _Bar(bass: 45, chord: aM, lead: [81, -1, 76, 73, 76, 81, 80, 78], harmony: [73, -1, 73, 69, 73, 76, 76, 73], drive: 2, fillAtEnd: true),

    _Bar(bass: 50, chord: dM, lead: [81, 83, 85, -1, 81, 78, 74, 78], harmony: [74, 78, 81, -1, 78, 74, 74, 74], drive: 2),
    _Bar(bass: 47, chord: bm, lead: [83, -1, 78, 74, 78, 83, 81, 78], harmony: [74, -1, 74, 71, 74, 78, 78, 74], drive: 2),
    _Bar(bass: 49, chord: cs7, lead: [80, 81, 80, 77, 73, 77, 80, 83], harmony: [73, 73, 73, 73, 68, 73, 77, 77], drive: 2),
    _Bar(bass: 54, chord: fsm, lead: [78, -1, 73, 78, 81, 80, 78, -1], harmony: [73, -1, 69, 73, 78, 76, 73, -1], drive: 2, fillAtEnd: true),

    _Bar(bass: 45, chord: aM, lead: [76, 81, 85, -1, 83, 81, 80, 76], drive: 1),
    _Bar(bass: 52, chord: eM, lead: [76, 80, 83, -1, 80, 76, 74, 71], drive: 1),
    _Bar(bass: 50, chord: dM, lead: [74, 78, 81, 85, 81, 78, 74, 73], drive: 2),
    _Bar(bass: 49, chord: cs7, lead: [73, 77, 80, 83, 85, 83, 80, 77], drive: 2, fillAtEnd: true),

    _Bar(bass: 54, chord: fsm, lead: [85, 87, 88, 85, 81, 80, 78, 81], harmony: [78, 80, 81, 78, 78, 76, 73, 78], drive: 2),
    _Bar(bass: 47, chord: bm, lead: [83, -1, 81, 78, 74, 78, 81, 83], harmony: [74, -1, 74, 74, 71, 74, 78, 78], drive: 2),
    _Bar(bass: 49, chord: cs7, lead: [80, 83, 85, 83, 80, 77, 73, 77], harmony: [73, 77, 80, 77, 73, 73, 68, 73], drive: 2),
    _Bar(bass: 49, chord: cs7, lead: [80, 77, 73, 71, 73, 77, 80, 73], drive: 2, fillAtEnd: true),
  ];

  return const _TrackSpec(
    filename: 'bgm_stage_3',
    title: 'Phantom Bamboo Wind',
    bpm: 150,
    voice: _TouhouLeadVoice.mysticFlute,
    bars: bars,
    masterGain: 0.70,
  );
}

// ===========================================================================
// 5) STAGE 4 (ACTO IV ESPEJO) — 152 BPM, 20 compases (~31.58 s), Do menor armónica
// ===========================================================================
_TrackSpec _buildStage4Spec() {
  const cm = [48, 51, 55, 60];
  const ab = [44, 48, 51, 56];
  const fm = [41, 44, 48, 53];
  const eb = [51, 55, 58, 63];
  const bb = [46, 50, 53, 58];
  const g7 = [43, 47, 50, 53]; // G - B - D - F

  const bars = <_Bar>[
    _Bar(bass: 48, chord: cm, lead: [72, -1, 75, 79, -1, 77, 75, 74], drive: 1),
    _Bar(bass: 44, chord: ab, lead: [75, -1, 79, 80, -1, 79, 75, 72], drive: 1),
    _Bar(bass: 41, chord: fm, lead: [77, -1, 75, 74, 72, 74, 75, -1], drive: 1),
    _Bar(bass: 43, chord: g7, lead: [74, -1, 71, 74, 79, -1, 74, 71], drive: 1, fillAtEnd: true),

    _Bar(bass: 48, chord: cm, lead: [84, -1, 79, 75, 74, 75, 79, 84], harmony: [75, -1, 75, 72, 71, 72, 75, 79], drive: 2),
    _Bar(bass: 44, chord: ab, lead: [80, -1, 79, 75, 72, 75, 79, 80], harmony: [75, -1, 72, 72, 68, 72, 75, 75], drive: 2),
    _Bar(bass: 51, chord: eb, lead: [82, 80, 79, 77, 75, 77, 79, 82], harmony: [75, 74, 72, 70, 70, 70, 74, 75], drive: 2),
    _Bar(bass: 46, chord: bb, lead: [81, -1, 77, 74, 70, 74, 77, 79], harmony: [74, -1, 74, 70, 65, 70, 74, 74], drive: 2, fillAtEnd: true),

    _Bar(bass: 41, chord: fm, lead: [80, -1, 77, 75, 72, 75, 77, 80], harmony: [72, -1, 72, 68, 68, 72, 72, 75], drive: 2),
    _Bar(bass: 48, chord: cm, lead: [79, -1, 75, 74, 72, 75, 79, -1], harmony: [72, -1, 72, 67, 67, 72, 75, -1], drive: 2),
    _Bar(bass: 43, chord: g7, lead: [77, 79, 77, 74, 71, 74, 77, 79], harmony: [71, 74, 71, 71, 67, 71, 74, 74], drive: 2),
    _Bar(bass: 48, chord: cm, lead: [75, -1, 72, 75, 79, 77, 75, -1], harmony: [72, -1, 67, 72, 75, 74, 72, -1], drive: 2, fillAtEnd: true),

    _Bar(bass: 44, chord: ab, lead: [75, 80, 84, -1, 82, 80, 79, 75], drive: 1),
    _Bar(bass: 51, chord: eb, lead: [75, 79, 82, -1, 79, 77, 75, 70], drive: 1),
    _Bar(bass: 41, chord: fm, lead: [72, 77, 80, 84, 80, 77, 72, 71], drive: 2),
    _Bar(bass: 43, chord: g7, lead: [71, 74, 77, 79, 83, 79, 77, 74], drive: 2, fillAtEnd: true),

    _Bar(bass: 48, chord: cm, lead: [84, 83, 84, 87, -1, 84, 80, 79], harmony: [75, 74, 75, 79, -1, 79, 75, 75], drive: 2),
    _Bar(bass: 41, chord: fm, lead: [80, -1, 79, 77, 75, 77, 80, 84], harmony: [72, -1, 72, 72, 68, 72, 75, 77], drive: 2),
    _Bar(bass: 43, chord: g7, lead: [83, 80, 79, 77, 74, 77, 79, 83], harmony: [74, 74, 71, 71, 67, 71, 74, 77], drive: 2),
    _Bar(bass: 43, chord: g7, lead: [79, 77, 74, 71, 74, 77, 74, 71], drive: 2, fillAtEnd: true),
  ];

  return const _TrackSpec(
    filename: 'bgm_stage_4',
    title: 'Pavilion of Broken Mirrors',
    bpm: 152,
    voice: _TouhouLeadVoice.crystalBell,
    bars: bars,
    masterGain: 0.70,
  );
}

// ===========================================================================
// 6) STAGE 5 (ACTO V ECLIPSE) — 154 BPM, 20 compases (~31.17 s), Sol menor armónica
// ===========================================================================
_TrackSpec _buildStage5Spec() {
  const gm = [43, 46, 50, 55];
  const eb = [51, 55, 58, 63];
  const cm = [48, 51, 55, 60];
  const fM = [41, 45, 48, 53];
  const bb = [46, 50, 53, 58];
  const d7 = [50, 54, 57, 60]; // D - F# - A - C

  const bars = <_Bar>[
    _Bar(bass: 43, chord: gm, lead: [74, -1, 79, 81, 82, -1, 81, 79], drive: 1),
    _Bar(bass: 51, chord: eb, lead: [79, -1, 75, 74, 75, 79, 82, -1], drive: 1),
    _Bar(bass: 48, chord: cm, lead: [84, -1, 79, 75, 74, 75, 79, 75], drive: 1),
    _Bar(bass: 50, chord: d7, lead: [78, -1, 74, 78, 81, -1, 78, 74], drive: 1, fillAtEnd: true),

    _Bar(bass: 43, chord: gm, lead: [86, -1, 82, 81, 79, 81, 82, 86], harmony: [79, -1, 79, 77, 74, 77, 79, 82], drive: 2),
    _Bar(bass: 41, chord: fM, lead: [84, -1, 81, 79, 77, 79, 81, 84], harmony: [77, -1, 77, 74, 72, 74, 77, 81], drive: 2),
    _Bar(bass: 51, chord: eb, lead: [82, -1, 79, 75, 74, 75, 79, 82], harmony: [75, -1, 75, 70, 70, 70, 75, 79], drive: 2),
    _Bar(bass: 50, chord: d7, lead: [81, 82, 81, 78, 74, -1, 78, 81], harmony: [74, 74, 74, 74, 69, -1, 74, 78], drive: 2, fillAtEnd: true),

    _Bar(bass: 48, chord: cm, lead: [84, 82, 84, 87, 84, 79, 75, 79], harmony: [75, 75, 75, 79, 79, 75, 72, 75], drive: 2),
    _Bar(bass: 43, chord: gm, lead: [82, -1, 79, 74, 79, 82, 81, 79], harmony: [74, -1, 74, 70, 74, 79, 77, 74], drive: 2),
    _Bar(bass: 46, chord: bb, lead: [81, -1, 77, 74, 77, 81, 82, 84], harmony: [74, -1, 74, 70, 74, 77, 77, 81], drive: 2),
    _Bar(bass: 50, chord: d7, lead: [82, 81, 78, 74, 78, 81, 78, -1], harmony: [74, 74, 74, 69, 74, 78, 74, -1], drive: 2, fillAtEnd: true),

    _Bar(bass: 51, chord: eb, lead: [79, 82, 87, -1, 86, 82, 79, 75], drive: 1),
    _Bar(bass: 48, chord: cm, lead: [79, 84, 87, -1, 84, 79, 75, 72], drive: 1),
    _Bar(bass: 41, chord: fM, lead: [77, 81, 84, 89, 84, 81, 77, 74], drive: 2),
    _Bar(bass: 50, chord: d7, lead: [74, 78, 81, 84, 86, 84, 81, 78], drive: 2, fillAtEnd: true),

    _Bar(bass: 43, chord: gm, lead: [86, 85, 86, 91, -1, 87, 86, 82], harmony: [79, 78, 79, 82, -1, 82, 79, 79], drive: 2),
    _Bar(bass: 48, chord: cm, lead: [84, -1, 82, 79, 75, 79, 82, 84], harmony: [75, -1, 75, 75, 72, 75, 75, 79], drive: 2),
    _Bar(bass: 50, chord: d7, lead: [86, 84, 82, 81, 78, 81, 84, 86], harmony: [78, 78, 74, 74, 74, 78, 81, 81], drive: 2),
    _Bar(bass: 50, chord: d7, lead: [81, 78, 74, 72, 74, 78, 81, 74], drive: 2, fillAtEnd: true),
  ];

  return const _TrackSpec(
    filename: 'bgm_stage_5',
    title: 'Stairway of the Void Eclipse',
    bpm: 154,
    voice: _TouhouLeadVoice.zunTrumpet,
    bars: bars,
    masterGain: 0.70,
  );
}

// ===========================================================================
// 7) STAGE 6 (ACTO VI LUNA ROJA) — 158 BPM, 22 compases (~33.42 s), Si menor armónica
// ===========================================================================
_TrackSpec _buildStage6Spec() {
  const bm = [47, 50, 54, 59];
  const gM = [43, 47, 50, 55];
  const em = [52, 55, 59, 64];
  const aM = [45, 49, 52, 57];
  const dM = [50, 54, 57, 62];
  const fs7 = [42, 46, 49, 52]; // F# - A# - C# - E

  const bars = <_Bar>[
    _Bar(bass: 47, chord: bm, lead: [71, -1, 74, 78, -1, 76, 74, 73], drive: 1),
    _Bar(bass: 43, chord: gM, lead: [74, -1, 78, 79, -1, 78, 74, 71], drive: 1),
    _Bar(bass: 52, chord: em, lead: [76, -1, 79, 83, -1, 81, 79, 76], drive: 1),
    _Bar(bass: 42, chord: fs7, lead: [78, -1, 73, 78, 82, -1, 78, 73], drive: 1, fillAtEnd: true),

    _Bar(bass: 47, chord: bm, lead: [83, -1, 78, 74, 73, 74, 78, 83], harmony: [74, -1, 74, 71, 70, 71, 74, 78], drive: 2),
    _Bar(bass: 45, chord: aM, lead: [81, -1, 76, 73, 71, 73, 76, 81], harmony: [73, -1, 73, 69, 69, 69, 73, 76], drive: 2),
    _Bar(bass: 43, chord: gM, lead: [79, -1, 74, 71, 69, 71, 74, 79], harmony: [71, -1, 71, 67, 67, 67, 71, 74], drive: 2),
    _Bar(bass: 42, chord: fs7, lead: [78, 79, 78, 73, 70, -1, 73, 78], harmony: [73, 73, 73, 70, 66, -1, 70, 73], drive: 2, fillAtEnd: true),

    _Bar(bass: 52, chord: em, lead: [83, 81, 83, 86, -1, 83, 79, 76], harmony: [76, 76, 76, 79, -1, 79, 76, 71], drive: 2),
    _Bar(bass: 50, chord: dM, lead: [81, -1, 78, 74, 78, 81, 86, 83], harmony: [74, -1, 74, 69, 74, 78, 81, 78], drive: 2),
    _Bar(bass: 43, chord: gM, lead: [83, -1, 79, 74, 79, 83, 81, 79], harmony: [74, -1, 71, 67, 71, 74, 74, 71], drive: 2),
    _Bar(bass: 42, chord: fs7, lead: [78, -1, 73, 70, 73, 78, 82, 85], harmony: [73, -1, 70, 66, 70, 73, 78, 78], drive: 2, fillAtEnd: true),

    _Bar(bass: 47, chord: bm, lead: [86, 85, 86, 90, -1, 86, 83, 78], drive: 2),
    _Bar(bass: 52, chord: em, lead: [83, -1, 86, 83, 81, 79, 76, 79], drive: 2),
    _Bar(bass: 45, chord: aM, lead: [81, -1, 85, 81, 79, 76, 73, 76], drive: 2),
    _Bar(bass: 50, chord: dM, lead: [78, 81, 86, 85, 83, 81, 78, 74], drive: 2, fillAtEnd: true),

    _Bar(bass: 43, chord: gM, lead: [79, 83, 86, -1, 83, 79, 74, 71], drive: 1),
    _Bar(bass: 52, chord: em, lead: [76, 79, 83, 86, 83, 79, 76, 74], drive: 1),
    _Bar(bass: 42, chord: fs7, lead: [73, 78, 82, 85, 86, 85, 82, 78], drive: 2),
    _Bar(bass: 47, chord: bm, lead: [83, -1, 86, 85, 83, 78, 74, 78], harmony: [78, -1, 78, 78, 74, 74, 71, 74], drive: 2),
    _Bar(bass: 42, chord: fs7, lead: [85, 83, 82, 78, 73, 78, 82, 85], harmony: [78, 78, 73, 73, 70, 73, 78, 78], drive: 2),
    _Bar(bass: 42, chord: fs7, lead: [82, 78, 73, 70, 73, 78, 73, 70], drive: 2, fillAtEnd: true),
  ];

  return const _TrackSpec(
    filename: 'bgm_stage_6',
    title: 'Altar of the Crimson Moon',
    bpm: 158,
    voice: _TouhouLeadVoice.hyperBrass,
    bars: bars,
    masterGain: 0.72,
  );
}

// ===========================================================================
// 8) BOSS 1 (KAGURA-01) — 162 BPM, 24 compases (~35.56 s), La menor armónica
// ===========================================================================
_TrackSpec _buildBoss1Spec() {
  const am = [57, 60, 64, 69];
  const fM = [53, 57, 60, 65];
  const dm = [50, 53, 57, 62];
  const gM = [55, 59, 62, 67];
  const cM = [60, 64, 67, 72];
  const e7 = [52, 56, 59, 64];

  const bars = <_Bar>[
    // Intro 4 compases
    _Bar(bass: 45, chord: am, lead: [69, 72, 76, 81, -1, 80, 76, 72], drive: 1),
    _Bar(bass: 41, chord: fM, lead: [77, -1, 76, 74, 72, 74, 76, 77], drive: 1),
    _Bar(bass: 50, chord: dm, lead: [81, 80, 77, 74, 72, 74, 77, 81], drive: 1),
    _Bar(bass: 40, chord: e7, lead: [80, 76, 74, 71, 68, 71, 74, 76], drive: 2, fillAtEnd: true),

    // Sección A ZUNpet clásica
    _Bar(bass: 45, chord: am, lead: [81, -1, 76, 72, 76, 81, 83, 84], harmony: [72, -1, 72, 69, 72, 76, 76, 79], drive: 2),
    _Bar(bass: 41, chord: fM, lead: [81, -1, 77, 76, 74, 76, 77, 81], harmony: [72, -1, 72, 72, 69, 72, 72, 77], drive: 2),
    _Bar(bass: 48, chord: cM, lead: [79, -1, 76, 72, 74, 76, 79, 84], harmony: [72, -1, 72, 67, 67, 72, 72, 79], drive: 2),
    _Bar(bass: 43, chord: gM, lead: [83, 81, 79, 76, 74, 76, 79, 81], harmony: [74, 74, 71, 71, 67, 71, 74, 74], drive: 2, fillAtEnd: true),

    _Bar(bass: 45, chord: am, lead: [84, -1, 83, 81, 80, 81, 84, 88], harmony: [76, -1, 76, 76, 72, 76, 79, 81], drive: 2),
    _Bar(bass: 50, chord: dm, lead: [86, -1, 84, 81, 77, 81, 84, 86], harmony: [77, -1, 77, 74, 74, 77, 77, 81], drive: 2),
    _Bar(bass: 40, chord: e7, lead: [83, 81, 80, 76, 74, 76, 80, 83], harmony: [76, 74, 71, 71, 68, 71, 74, 76], drive: 2),
    _Bar(bass: 45, chord: am, lead: [81, -1, 76, 72, 76, 81, 80, 76], harmony: [72, -1, 69, 69, 72, 76, 74, 72], drive: 2, fillAtEnd: true),

    // Sección B barroca rápida
    _Bar(bass: 50, chord: dm, lead: [77, 81, 86, 84, 81, 77, 74, 77], harmony: [69, 74, 77, 77, 74, 74, 69, 74], drive: 2),
    _Bar(bass: 43, chord: gM, lead: [79, 83, 86, 84, 83, 79, 74, 79], harmony: [71, 74, 79, 79, 74, 74, 71, 74], drive: 2),
    _Bar(bass: 48, chord: cM, lead: [76, 79, 84, 83, 79, 76, 72, 76], harmony: [72, 72, 79, 79, 72, 72, 67, 72], drive: 2),
    _Bar(bass: 41, chord: fM, lead: [77, 81, 84, 81, 77, 74, 72, 74], harmony: [69, 72, 77, 77, 72, 69, 69, 69], drive: 2, fillAtEnd: true),

    _Bar(bass: 50, chord: dm, lead: [77, 76, 74, 72, 74, 77, 81, 84], drive: 2),
    _Bar(bass: 40, chord: e7, lead: [83, 80, 76, 74, 71, 74, 76, 80], drive: 2),
    _Bar(bass: 45, chord: am, lead: [81, 80, 81, 84, 88, 84, 81, 76], drive: 2),
    _Bar(bass: 41, chord: fM, lead: [77, 81, 84, 86, 84, 81, 77, 76], drive: 2, fillAtEnd: true),

    // Repetición final con turnaround E7 -> Am
    _Bar(bass: 45, chord: am, lead: [88, -1, 84, 83, 81, 76, 81, 84], harmony: [81, -1, 79, 76, 76, 72, 76, 79], drive: 2),
    _Bar(bass: 50, chord: dm, lead: [86, -1, 84, 81, 77, 74, 77, 81], harmony: [77, -1, 77, 74, 74, 69, 74, 77], drive: 2),
    _Bar(bass: 40, chord: e7, lead: [83, 80, 76, 74, 76, 80, 83, 88], harmony: [76, 74, 71, 68, 71, 74, 76, 80], drive: 2),
    _Bar(bass: 40, chord: e7, lead: [83, 80, 76, 74, 71, 68, 71, 76], drive: 2, fillAtEnd: true),
  ];

  return const _TrackSpec(
    filename: 'bgm_boss_1',
    title: 'Dance of the Scarlet Barrier ~ Kagura',
    bpm: 162,
    voice: _TouhouLeadVoice.zunTrumpet,
    bars: bars,
    masterGain: 0.72,
  );
}

// ===========================================================================
// 9) BOSS 2 (HOTARU-IX) — 166 BPM, 24 compases (~34.70 s), Mi menor armónica
// ===========================================================================
_TrackSpec _buildBoss2Spec() {
  const em = [52, 55, 59, 64];
  const cM = [48, 52, 55, 60];
  const am = [45, 48, 52, 57];
  const dM = [50, 54, 57, 62];
  const gM = [43, 47, 50, 55];
  const b7 = [47, 51, 54, 57];

  const bars = <_Bar>[
    _Bar(bass: 52, chord: em, lead: [76, 79, 83, 88, -1, 87, 83, 79], drive: 1),
    _Bar(bass: 48, chord: cM, lead: [84, -1, 83, 79, 76, 79, 83, 84], drive: 1),
    _Bar(bass: 45, chord: am, lead: [84, 83, 81, 76, 72, 76, 81, 84], drive: 1),
    _Bar(bass: 47, chord: b7, lead: [83, 78, 75, 71, 75, 78, 81, 83], drive: 2, fillAtEnd: true),

    _Bar(bass: 52, chord: em, lead: [83, -1, 79, 76, 79, 83, 86, 88], harmony: [76, -1, 76, 71, 76, 79, 79, 83], drive: 2),
    _Bar(bass: 50, chord: dM, lead: [86, -1, 81, 78, 74, 78, 81, 86], harmony: [78, -1, 78, 74, 74, 74, 78, 81], drive: 2),
    _Bar(bass: 48, chord: cM, lead: [84, -1, 79, 76, 72, 76, 79, 84], harmony: [76, -1, 76, 72, 72, 72, 76, 79], drive: 2),
    _Bar(bass: 47, chord: b7, lead: [83, 81, 78, 75, 71, 75, 78, 83], harmony: [78, 75, 75, 71, 66, 71, 75, 78], drive: 2, fillAtEnd: true),

    _Bar(bass: 43, chord: gM, lead: [83, 86, 91, 88, 86, 83, 79, 83], harmony: [74, 79, 83, 83, 79, 79, 74, 79], drive: 2),
    _Bar(bass: 45, chord: am, lead: [84, -1, 81, 76, 79, 81, 84, 88], harmony: [76, -1, 76, 72, 72, 76, 76, 81], drive: 2),
    _Bar(bass: 47, chord: b7, lead: [87, 84, 83, 78, 75, 78, 83, 87], harmony: [78, 78, 75, 75, 71, 75, 78, 81], drive: 2),
    _Bar(bass: 52, chord: em, lead: [88, -1, 83, 79, 76, 79, 83, -1], harmony: [79, -1, 76, 76, 71, 76, 79, -1], drive: 2, fillAtEnd: true),

    _Bar(bass: 45, chord: am, lead: [81, 84, 88, 84, 81, 76, 72, 76], harmony: [72, 76, 81, 76, 76, 72, 69, 72], drive: 2),
    _Bar(bass: 50, chord: dM, lead: [81, 86, 90, 86, 81, 78, 74, 78], harmony: [74, 78, 81, 78, 78, 74, 69, 74], drive: 2),
    _Bar(bass: 43, chord: gM, lead: [79, 83, 86, 83, 79, 74, 71, 74], harmony: [71, 74, 79, 74, 74, 71, 67, 71], drive: 2),
    _Bar(bass: 48, chord: cM, lead: [79, 84, 88, 84, 79, 76, 72, 76], harmony: [72, 76, 79, 76, 76, 72, 67, 72], drive: 2, fillAtEnd: true),

    _Bar(bass: 45, chord: am, lead: [84, 83, 81, 79, 76, 79, 81, 84], drive: 2),
    _Bar(bass: 47, chord: b7, lead: [83, 81, 78, 75, 71, 75, 78, 81], drive: 2),
    _Bar(bass: 52, chord: em, lead: [79, 83, 88, 87, 88, 83, 79, 76], drive: 2),
    _Bar(bass: 48, chord: cM, lead: [79, 83, 84, 88, 84, 83, 79, 76], drive: 2, fillAtEnd: true),

    _Bar(bass: 52, chord: em, lead: [88, -1, 83, 81, 79, 76, 79, 83], harmony: [79, -1, 76, 74, 76, 71, 76, 79], drive: 2),
    _Bar(bass: 45, chord: am, lead: [84, -1, 81, 76, 72, 76, 81, 84], harmony: [76, -1, 76, 72, 69, 72, 76, 76], drive: 2),
    _Bar(bass: 47, chord: b7, lead: [87, 84, 83, 78, 75, 78, 83, 87], harmony: [78, 78, 75, 75, 71, 75, 78, 81], drive: 2),
    _Bar(bass: 47, chord: b7, lead: [83, 78, 75, 71, 75, 78, 81, 75], drive: 2, fillAtEnd: true),
  ];

  return const _TrackSpec(
    filename: 'bgm_boss_2',
    title: 'Crimson Firefly Weaver ~ Hotaru',
    bpm: 166,
    voice: _TouhouLeadVoice.baroqueLead,
    bars: bars,
    masterGain: 0.72,
  );
}

// ===========================================================================
// 10) BOSS 3 (SUISEI-3) — 168 BPM, 24 compases (~34.29 s), Sol menor melódica
// ===========================================================================
_TrackSpec _buildBoss3Spec() {
  const gm = [43, 46, 50, 55];
  const cm = [48, 51, 55, 60];
  const eb = [51, 55, 58, 63];
  const fM = [41, 45, 48, 53];
  const bb = [46, 50, 53, 58];
  const d7 = [50, 54, 57, 60];

  const bars = <_Bar>[
    _Bar(bass: 43, chord: gm, lead: [74, 79, 82, 86, -1, 85, 82, 79], drive: 1),
    _Bar(bass: 51, chord: eb, lead: [82, -1, 79, 75, 74, 75, 79, 82], drive: 1),
    _Bar(bass: 48, chord: cm, lead: [84, 82, 79, 75, 72, 75, 79, 84], drive: 1),
    _Bar(bass: 50, chord: d7, lead: [81, 78, 74, 69, 74, 78, 81, 84], drive: 2, fillAtEnd: true),

    _Bar(bass: 43, chord: gm, lead: [86, -1, 82, 81, 79, 81, 82, 86], harmony: [79, -1, 79, 77, 74, 77, 79, 82], drive: 2),
    _Bar(bass: 41, chord: fM, lead: [84, -1, 81, 79, 77, 79, 81, 84], harmony: [77, -1, 77, 74, 72, 74, 77, 81], drive: 2),
    _Bar(bass: 51, chord: eb, lead: [82, -1, 79, 75, 74, 75, 79, 82], harmony: [75, -1, 75, 70, 70, 70, 75, 79], drive: 2),
    _Bar(bass: 50, chord: d7, lead: [81, 82, 81, 78, 74, 78, 81, 84], harmony: [74, 74, 74, 74, 69, 74, 78, 78], drive: 2, fillAtEnd: true),

    _Bar(bass: 46, chord: bb, lead: [86, 84, 82, 77, 74, 77, 82, 86], harmony: [77, 77, 74, 74, 70, 74, 77, 82], drive: 2),
    _Bar(bass: 48, chord: cm, lead: [84, -1, 79, 75, 79, 84, 86, 87], harmony: [75, -1, 75, 72, 75, 79, 79, 84], drive: 2),
    _Bar(bass: 50, chord: d7, lead: [86, 84, 81, 78, 74, 78, 81, 86], harmony: [78, 78, 74, 74, 69, 74, 78, 81], drive: 2),
    _Bar(bass: 43, chord: gm, lead: [82, -1, 79, 74, 79, 82, 81, 79], harmony: [74, -1, 74, 70, 74, 79, 77, 74], drive: 2, fillAtEnd: true),

    _Bar(bass: 48, chord: cm, lead: [79, 84, 87, 84, 79, 75, 72, 75], drive: 2),
    _Bar(bass: 41, chord: fM, lead: [77, 81, 84, 89, 84, 81, 77, 74], drive: 2),
    _Bar(bass: 46, chord: bb, lead: [77, 82, 86, 82, 77, 74, 70, 74], drive: 2),
    _Bar(bass: 51, chord: eb, lead: [79, 82, 87, 82, 79, 75, 74, 75], drive: 2, fillAtEnd: true),

    _Bar(bass: 48, chord: cm, lead: [84, 82, 79, 75, 74, 75, 79, 84], drive: 2),
    _Bar(bass: 50, chord: d7, lead: [81, 78, 74, 72, 74, 78, 81, 84], drive: 2),
    _Bar(bass: 43, chord: gm, lead: [86, 85, 86, 91, 86, 82, 79, 74], drive: 2),
    _Bar(bass: 51, chord: eb, lead: [82, 84, 87, 86, 82, 79, 75, 79], drive: 2, fillAtEnd: true),

    _Bar(bass: 43, chord: gm, lead: [86, -1, 82, 79, 74, 79, 82, 86], harmony: [79, -1, 79, 74, 70, 74, 79, 82], drive: 2),
    _Bar(bass: 48, chord: cm, lead: [84, -1, 79, 75, 72, 75, 79, 84], harmony: [75, -1, 75, 72, 72, 72, 75, 79], drive: 2),
    _Bar(bass: 50, chord: d7, lead: [86, 84, 81, 78, 74, 78, 81, 86], harmony: [78, 78, 74, 74, 69, 74, 78, 81], drive: 2),
    _Bar(bass: 50, chord: d7, lead: [81, 78, 74, 69, 74, 78, 81, 74], drive: 2, fillAtEnd: true),
  ];

  return const _TrackSpec(
    filename: 'bgm_boss_3',
    title: 'Jade Comet Oracle ~ Suisei',
    bpm: 168,
    voice: _TouhouLeadVoice.zunTrumpet,
    bars: bars,
    masterGain: 0.72,
  );
}

// ===========================================================================
// 11) BOSS 4 (BENI-V) — 170 BPM, 24 compases (~33.88 s), Do# menor armónica
// ===========================================================================
_TrackSpec _buildBoss4Spec() {
  const csm = [49, 52, 56, 61];
  const aM = [45, 49, 52, 57];
  const fsm = [42, 45, 49, 54];
  const bM = [47, 51, 54, 59];
  const eM = [52, 56, 59, 64];
  const gs7 = [44, 48, 51, 54]; // G# - C(B#) - D# - F#

  const bars = <_Bar>[
    _Bar(bass: 49, chord: csm, lead: [73, 76, 80, 85, -1, 84, 80, 76], drive: 1),
    _Bar(bass: 45, chord: aM, lead: [81, -1, 80, 76, 73, 76, 80, 81], drive: 1),
    _Bar(bass: 42, chord: fsm, lead: [81, 80, 78, 73, 69, 73, 78, 81], drive: 1),
    _Bar(bass: 44, chord: gs7, lead: [80, 75, 72, 68, 72, 75, 80, 84], drive: 2, fillAtEnd: true),

    _Bar(bass: 49, chord: csm, lead: [85, -1, 80, 76, 75, 76, 80, 85], harmony: [76, -1, 76, 73, 72, 73, 76, 80], drive: 2),
    _Bar(bass: 47, chord: bM, lead: [83, -1, 80, 78, 75, 78, 80, 83], harmony: [75, -1, 75, 73, 71, 73, 75, 80], drive: 2),
    _Bar(bass: 45, chord: aM, lead: [81, -1, 76, 73, 71, 73, 76, 81], harmony: [73, -1, 73, 69, 69, 69, 73, 76], drive: 2),
    _Bar(bass: 44, chord: gs7, lead: [80, 81, 80, 75, 72, 75, 80, 84], harmony: [75, 75, 75, 72, 68, 72, 75, 80], drive: 2, fillAtEnd: true),

    _Bar(bass: 52, chord: eM, lead: [83, 85, 88, 85, 83, 80, 76, 80], harmony: [76, 80, 83, 80, 80, 76, 71, 76], drive: 2),
    _Bar(bass: 42, chord: fsm, lead: [81, -1, 78, 73, 76, 78, 81, 85], harmony: [73, -1, 73, 69, 69, 73, 73, 78], drive: 2),
    _Bar(bass: 44, chord: gs7, lead: [84, 81, 80, 75, 72, 75, 80, 84], harmony: [75, 75, 72, 72, 68, 72, 75, 78], drive: 2),
    _Bar(bass: 49, chord: csm, lead: [85, -1, 80, 76, 73, 76, 80, -1], harmony: [76, -1, 73, 73, 68, 73, 76, -1], drive: 2, fillAtEnd: true),

    _Bar(bass: 42, chord: fsm, lead: [78, 81, 85, 81, 78, 73, 69, 73], drive: 2),
    _Bar(bass: 47, chord: bM, lead: [78, 83, 87, 83, 78, 75, 71, 75], drive: 2),
    _Bar(bass: 52, chord: eM, lead: [76, 80, 83, 88, 83, 80, 76, 73], drive: 2),
    _Bar(bass: 45, chord: aM, lead: [76, 81, 85, 81, 76, 73, 69, 73], drive: 2, fillAtEnd: true),

    _Bar(bass: 42, chord: fsm, lead: [81, 80, 78, 76, 73, 76, 78, 81], drive: 2),
    _Bar(bass: 44, chord: gs7, lead: [80, 78, 75, 72, 68, 72, 75, 80], drive: 2),
    _Bar(bass: 49, chord: csm, lead: [76, 80, 85, 84, 85, 80, 76, 73], drive: 2),
    _Bar(bass: 45, chord: aM, lead: [76, 81, 85, 88, 85, 81, 76, 73], drive: 2, fillAtEnd: true),

    _Bar(bass: 49, chord: csm, lead: [85, -1, 80, 76, 73, 76, 80, 85], harmony: [76, -1, 76, 73, 68, 73, 76, 80], drive: 2),
    _Bar(bass: 42, chord: fsm, lead: [81, -1, 78, 73, 69, 73, 78, 81], harmony: [73, -1, 73, 69, 66, 69, 73, 78], drive: 2),
    _Bar(bass: 44, chord: gs7, lead: [84, 81, 80, 75, 72, 75, 80, 84], harmony: [75, 75, 72, 72, 68, 72, 75, 78], drive: 2),
    _Bar(bass: 44, chord: gs7, lead: [80, 75, 72, 68, 72, 75, 80, 72], drive: 2, fillAtEnd: true),
  ];

  return const _TrackSpec(
    filename: 'bgm_boss_4',
    title: 'Crimson Reflection ~ Beni-V',
    bpm: 170,
    voice: _TouhouLeadVoice.crystalBell,
    bars: bars,
    masterGain: 0.72,
  );
}

// ===========================================================================
// 12) BOSS 5 (TSUKUYOMI-0) & BOSS_THEME_BASE — 172 BPM, Re menor armónica
//     Intro de 4 compases + loop barroco de 16/20 compases estilo ZUNpet
// ===========================================================================
List<_Bar> _bossBaseBars({required int loopRepeats}) {
  const dm = [50, 53, 57, 62];
  const bb = [46, 50, 53, 58];
  const cM = [48, 52, 55, 60];
  const fM = [53, 57, 60, 65];
  const gm = [43, 46, 50, 55];
  const a7 = [45, 49, 52, 55]; // A - C# - E - G (menor armónica de Dm)

  // 4 compases de intro barroco
  const intro = <_Bar>[
    _Bar(bass: 50, chord: dm, lead: [69, 74, 77, 81, -1, 79, 77, 76], drive: 1),
    _Bar(bass: 46, chord: bb, lead: [74, -1, 77, 82, 81, 77, 74, 70], drive: 1),
    _Bar(bass: 43, chord: gm, lead: [79, 77, 74, 70, 74, 77, 79, 82], drive: 1),
    _Bar(bass: 45, chord: a7, lead: [81, 79, 76, 73, 69, 73, 76, 79], drive: 2, fillAtEnd: true),
  ];

  // Loop principal de 16 compases en Re menor armónica
  const loop16 = <_Bar>[
    _Bar(bass: 50, chord: dm, lead: [81, -1, 77, 74, 76, 77, 81, 86], harmony: [74, -1, 74, 69, 72, 74, 77, 81], drive: 2),
    _Bar(bass: 46, chord: bb, lead: [82, -1, 81, 77, 74, 77, 81, 82], harmony: [74, -1, 74, 70, 70, 74, 77, 77], drive: 2),
    _Bar(bass: 48, chord: cM, lead: [79, -1, 76, 72, 74, 76, 79, 84], harmony: [72, -1, 72, 67, 67, 72, 76, 79], drive: 2),
    _Bar(bass: 45, chord: a7, lead: [81, 79, 76, 73, 69, 73, 76, 81], harmony: [73, 73, 69, 69, 64, 69, 73, 76], drive: 2, fillAtEnd: true),

    _Bar(bass: 50, chord: dm, lead: [86, -1, 84, 81, 77, 81, 86, 89], harmony: [77, -1, 77, 74, 74, 77, 81, 84], drive: 2),
    _Bar(bass: 43, chord: gm, lead: [86, -1, 82, 79, 74, 79, 82, 86], harmony: [79, -1, 79, 74, 70, 74, 79, 82], drive: 2),
    _Bar(bass: 48, chord: cM, lead: [84, 82, 81, 79, 76, 79, 81, 84], harmony: [76, 76, 72, 72, 67, 72, 76, 79], drive: 2),
    _Bar(bass: 53, chord: fM, lead: [81, -1, 77, 76, 74, 72, 74, 77], harmony: [72, -1, 72, 72, 69, 69, 69, 72], drive: 2, fillAtEnd: true),

    _Bar(bass: 43, chord: gm, lead: [79, 82, 86, 82, 79, 74, 70, 74], harmony: [70, 74, 79, 74, 74, 70, 67, 70], drive: 2),
    _Bar(bass: 50, chord: dm, lead: [77, 81, 86, 81, 77, 74, 69, 74], harmony: [69, 74, 77, 74, 74, 69, 65, 69], drive: 2),
    _Bar(bass: 45, chord: a7, lead: [76, 79, 81, 85, 81, 79, 76, 73], harmony: [69, 73, 76, 79, 76, 73, 69, 69], drive: 2),
    _Bar(bass: 46, chord: bb, lead: [74, 77, 82, 86, 82, 77, 74, 70], harmony: [70, 74, 77, 82, 77, 74, 70, 70], drive: 2, fillAtEnd: true),

    _Bar(bass: 43, chord: gm, lead: [79, -1, 82, 81, 79, 77, 74, 79], harmony: [74, -1, 74, 74, 70, 70, 70, 74], drive: 2),
    _Bar(bass: 46, chord: bb, lead: [82, -1, 81, 77, 74, 77, 81, 82], harmony: [74, -1, 74, 74, 70, 74, 74, 77], drive: 2),
    _Bar(bass: 45, chord: a7, lead: [85, 82, 81, 79, 76, 73, 76, 81], harmony: [76, 76, 73, 73, 69, 69, 73, 76], drive: 2),
    _Bar(bass: 45, chord: a7, lead: [79, 76, 73, 69, 73, 76, 79, 73], drive: 2, fillAtEnd: true),
  ];

  final out = <_Bar>[...intro, ...loop16];
  if (loopRepeats > 0) {
    out.addAll(loop16.take(loopRepeats));
  }
  return out;
}

_TrackSpec _buildBossThemeBaseSpec() {
  return _TrackSpec(
    filename: 'boss_theme_base',
    title: 'Boss Theme Base (Touhou Style 172 BPM)',
    bpm: 172,
    voice: _TouhouLeadVoice.zunTrumpet,
    bars: _bossBaseBars(loopRepeats: 0), // 4 intro + 16 loop = 20 compases exactos
    masterGain: 0.74,
  );
}

_TrackSpec _buildBoss5Spec() {
  return _TrackSpec(
    filename: 'bgm_boss_5',
    title: 'Void Sentinel ~ Tsukuyomi-0',
    bpm: 172,
    voice: _TouhouLeadVoice.zunTrumpet,
    bars: _bossBaseBars(loopRepeats: 4), // 24 compases (~33.49 s > 30 s)
    masterGain: 0.74,
  );
}

// ===========================================================================
// 13) BOSS 6 (HYPERGRID-Ω) — 176 BPM, 24 compases (~32.73 s), Fa# menor armónica
// ===========================================================================
_TrackSpec _buildBoss6Spec() {
  const fsm = [54, 57, 61, 66];
  const dM = [50, 54, 57, 62];
  const eM = [52, 56, 59, 64];
  const bm = [47, 50, 54, 59];
  const aM = [45, 49, 52, 57];
  const cs7 = [49, 53, 56, 59];

  const bars = <_Bar>[
    _Bar(bass: 54, chord: fsm, lead: [78, 81, 85, 90, -1, 89, 85, 81], drive: 2),
    _Bar(bass: 50, chord: dM, lead: [86, -1, 85, 81, 78, 81, 85, 86], drive: 2),
    _Bar(bass: 47, chord: bm, lead: [86, 85, 83, 78, 74, 78, 83, 86], drive: 2),
    _Bar(bass: 49, chord: cs7, lead: [85, 80, 77, 73, 77, 80, 83, 85], drive: 2, fillAtEnd: true),

    _Bar(bass: 54, chord: fsm, lead: [90, -1, 85, 81, 80, 81, 85, 90], harmony: [81, -1, 81, 78, 77, 78, 81, 85], drive: 2),
    _Bar(bass: 52, chord: eM, lead: [88, -1, 83, 80, 76, 80, 83, 88], harmony: [80, -1, 80, 76, 76, 76, 80, 83], drive: 2),
    _Bar(bass: 50, chord: dM, lead: [86, -1, 81, 78, 74, 78, 81, 86], harmony: [78, -1, 78, 74, 74, 74, 78, 81], drive: 2),
    _Bar(bass: 49, chord: cs7, lead: [85, 86, 85, 80, 77, 80, 85, 89], harmony: [80, 80, 80, 77, 73, 77, 80, 83], drive: 2, fillAtEnd: true),

    _Bar(bass: 45, chord: aM, lead: [88, 90, 93, 90, 88, 85, 81, 85], harmony: [81, 85, 88, 85, 85, 81, 76, 81], drive: 2),
    _Bar(bass: 47, chord: bm, lead: [86, -1, 83, 78, 81, 83, 86, 90], harmony: [78, -1, 78, 74, 74, 78, 78, 83], drive: 2),
    _Bar(bass: 49, chord: cs7, lead: [89, 86, 85, 80, 77, 80, 85, 89], harmony: [80, 80, 77, 77, 73, 77, 80, 83], drive: 2),
    _Bar(bass: 54, chord: fsm, lead: [90, -1, 85, 81, 78, 81, 85, -1], harmony: [81, -1, 78, 78, 73, 78, 81, -1], drive: 2, fillAtEnd: true),

    _Bar(bass: 47, chord: bm, lead: [83, 86, 90, 86, 83, 78, 74, 78], harmony: [74, 78, 83, 78, 78, 74, 71, 74], drive: 2),
    _Bar(bass: 52, chord: eM, lead: [83, 88, 92, 88, 83, 80, 76, 80], harmony: [76, 80, 83, 80, 80, 76, 71, 76], drive: 2),
    _Bar(bass: 45, chord: aM, lead: [81, 85, 88, 85, 81, 76, 73, 76], harmony: [73, 76, 81, 76, 76, 73, 69, 73], drive: 2),
    _Bar(bass: 50, chord: dM, lead: [81, 86, 90, 86, 81, 78, 74, 78], harmony: [74, 78, 81, 78, 78, 74, 69, 74], drive: 2, fillAtEnd: true),

    _Bar(bass: 47, chord: bm, lead: [86, 85, 83, 81, 78, 81, 83, 86], drive: 2),
    _Bar(bass: 49, chord: cs7, lead: [85, 83, 80, 77, 73, 77, 80, 85], drive: 2),
    _Bar(bass: 54, chord: fsm, lead: [81, 85, 90, 89, 90, 85, 81, 78], drive: 2),
    _Bar(bass: 50, chord: dM, lead: [81, 86, 90, 93, 90, 86, 81, 78], drive: 2, fillAtEnd: true),

    _Bar(bass: 54, chord: fsm, lead: [90, -1, 85, 81, 78, 81, 85, 90], harmony: [81, -1, 81, 78, 73, 78, 81, 85], drive: 2),
    _Bar(bass: 47, chord: bm, lead: [86, -1, 83, 78, 74, 78, 83, 86], harmony: [78, -1, 78, 74, 71, 74, 78, 83], drive: 2),
    _Bar(bass: 49, chord: cs7, lead: [89, 86, 85, 80, 77, 80, 85, 89], harmony: [80, 80, 77, 77, 73, 77, 80, 83], drive: 2),
    _Bar(bass: 49, chord: cs7, lead: [85, 80, 77, 73, 77, 80, 85, 77], drive: 2, fillAtEnd: true),
  ];

  return const _TrackSpec(
    filename: 'bgm_boss_6',
    title: 'Grand Apotheosis ~ Hypergrid Matrix',
    bpm: 176,
    voice: _TouhouLeadVoice.hyperBrass,
    bars: bars,
    masterGain: 0.74,
  );
}

// ===========================================================================
// MOTOR DE SÍNTESIS TOUHOU / ZUN (22.05 kHz, Biquad + PolyBLEP + Bucle Continuo)
// ===========================================================================
Float64List _renderTouhouBgm(_TrackSpec spec) {
  final sr = bgmSampleRate;
  final bars = spec.bars;
  final beatSec = 60.0 / spec.bpm;
  final barSec = beatSec * 4.0;
  final totalSec = bars.length * barSec;
  final totalSamples = (totalSec * sr).round();

  final crossfadeLen = math.min((0.065 * sr).round(), totalSamples ~/ 6);
  final warmupSamples = (barSec * sr).round();
  final rawSamplesLen = warmupSamples + totalSamples + crossfadeLen;
  final leadBus = Float64List(rawSamplesLen);
  final rhythmBus = Float64List(rawSamplesLen);
  final noise = DeterministicNoise(2026 + spec.bpm.round());

  final leadFilter = BiquadFilter.lowPass(
    sampleRate: sr.toDouble(),
    cutoffHz: 4200,
    q: 1.0,
  );
  final snareFilter = BiquadFilter.bandPass(
    sampleRate: sr.toDouble(),
    centerHz: 2150,
    q: 1.1,
  );
  final hatFilter = BiquadFilter.highPass(
    sampleRate: sr.toDouble(),
    cutoffHz: 6200,
    q: 0.9,
  );
  final bassFilter = BiquadFilter.lowPass(
    sampleRate: sr.toDouble(),
    cutoffHz: 780,
    q: 1.15,
  );

  double leadPhase = 0.0;
  double leadDetunePhase = 0.0;
  double harmPhase = 0.0;
  double arpPhase = 0.0;
  double bassPhase = 0.0;
  double subPhase = 0.0;

  int lastLeadStepGlobal = -1;
  int activeLeadMidi = 0;
  double leadNoteAge = 0.0;

  int lastHarmStepGlobal = -1;
  int activeHarmMidi = 0;
  double harmNoteAge = 0.0;

  int lastSixteenthGlobal = -1;

  for (int i = 0; i < rawSamplesLen; i++) {
    final tSec = i / sr;
    final totalBeats = tSec / beatSec;
    final seqBarIdx = (totalBeats / 4.0).floor();
    final bar = bars[(seqBarIdx + bars.length - 1) % bars.length];
    final beatInBar = totalBeats - seqBarIdx * 4.0;
    final eighthInBar = (beatInBar * 2.0).floor().clamp(0, 7);
    final sixteenthPos = beatInBar * 4.0;
    final sixteenthInBar = sixteenthPos.floor().clamp(0, 15);
    final sixteenthFrac = sixteenthPos - sixteenthInBar;

    // 1) Lead Touhou (ZUNpet / Flauta / Koto / Bell / Brass)
    final stepGlobal = seqBarIdx * 8 + eighthInBar;
    if (stepGlobal != lastLeadStepGlobal) {
      lastLeadStepGlobal = stepGlobal;
      final lv = bar.lead[eighthInBar];
      if (lv == 0) {
        activeLeadMidi = 0;
      } else if (lv > 0) {
        activeLeadMidi = lv;
        leadNoteAge = 0.0;
      }
    }
    leadNoteAge += 1.0 / sr;

    double leadSample = 0.0;
    if (activeLeadMidi > 0) {
      final baseHz = midiToHz(activeLeadMidi);
      // Pitch scoop suave estilo trompeta ZUN + vibrato retrasado
      final scoop = spec.voice == _TouhouLeadVoice.zunTrumpet ||
              spec.voice == _TouhouLeadVoice.hyperBrass
          ? (1.0 - 0.018 * math.exp(-leadNoteAge * 42.0))
          : 1.0;
      final vibDepth = leadNoteAge > 0.07 ? 0.0055 : 0.0;
      final vib = 1.0 + math.sin(leadNoteAge * 5.8 * math.pi * 2.0) * vibDepth;
      final hz = baseHz * scoop * vib;
      leadPhase += hz / sr;
      leadDetunePhase += (hz * 1.0038) / sr;

      final attack = (leadNoteAge / 0.014).clamp(0.0, 1.0);
      final decay = spec.voice == _TouhouLeadVoice.kotoPluck ||
              spec.voice == _TouhouLeadVoice.crystalBell
          ? math.exp(-leadNoteAge * 5.2).clamp(0.12, 1.0)
          : math.exp(-leadNoteAge * 2.0).clamp(0.40, 1.0);

      if (i % 8 == 0) {
        final fc = spec.voice == _TouhouLeadVoice.mysticFlute
            ? 2900.0
            : (1900.0 + 3400.0 * math.exp(-leadNoteAge * 5.5));
        leadFilter.setLowPass(sampleRate: sr.toDouble(), cutoffHz: fc, q: 1.15);
      }

      final raw = switch (spec.voice) {
        _TouhouLeadVoice.zunTrumpet =>
          polyBlepSaw(leadPhase, hz, sr.toDouble()) * 0.48 +
              polyBlepSquare(leadDetunePhase, hz, sr.toDouble(), duty: 0.32) * 0.28 +
              polyBlepSaw(leadPhase * 2.0, hz * 2.0, sr.toDouble()) * 0.18 +
              oscSine(leadPhase) * 0.16,
        _TouhouLeadVoice.hyperBrass =>
          polyBlepSaw(leadPhase, hz, sr.toDouble()) * 0.44 +
              polyBlepSaw(leadDetunePhase, hz, sr.toDouble()) * 0.34 +
              polyBlepSquare(leadPhase * 0.5, hz * 0.5, sr.toDouble(), duty: 0.5) * 0.22,
        _TouhouLeadVoice.baroqueLead =>
          polyBlepSquare(leadPhase, hz, sr.toDouble(), duty: 0.36) * 0.50 +
              polyBlepSaw(leadDetunePhase, hz, sr.toDouble()) * 0.32 +
              oscTriangle(leadPhase * 2.0) * 0.18,
        _TouhouLeadVoice.kotoPluck =>
          oscTriangle(leadPhase) * 0.44 +
              polyBlepSaw(leadDetunePhase, hz, sr.toDouble()) * 0.30 +
              oscSine(leadPhase * 2.0) * 0.18 +
              oscSine(leadPhase * 3.0) * 0.08,
        _TouhouLeadVoice.mysticFlute =>
          oscSine(leadPhase) * 0.56 +
              oscTriangle(leadDetunePhase) * 0.26 +
              oscSine(leadPhase * 2.0) * 0.14 +
              oscSine(leadPhase * 3.0) * 0.04,
        _TouhouLeadVoice.crystalBell =>
          oscSine(leadPhase) * 0.48 +
              oscTriangle(leadPhase * 2.0) * 0.30 +
              polyBlepSquare(leadDetunePhase, hz, sr.toDouble(), duty: 0.25) * 0.22,
      };
      leadSample = leadFilter.process(raw) * 0.34 * attack * decay;
    }

    // 2) Contramelodía / tercera armónica Touhou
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
          harmNoteAge = 0.0;
        }
      }
    }
    harmNoteAge += 1.0 / sr;

    double harmSample = 0.0;
    if (activeHarmMidi > 0) {
      final hz = midiToHz(activeHarmMidi);
      harmPhase += hz / sr;
      final attack = (harmNoteAge / 0.015).clamp(0.0, 1.0);
      final decay = math.exp(-harmNoteAge * 2.6).clamp(0.28, 1.0);
      harmSample = (polyBlepSaw(harmPhase, hz, sr.toDouble()) * 0.45 +
              oscTriangle(harmPhase) * 0.55) *
          0.16 *
          attack *
          decay;
    }

    leadBus[i] = leadSample + harmSample;

    // 3) Piano barroco constante en semicorcheas
    final arpIdx = _arpOrder[sixteenthInBar] % bar.chord.length;
    final arpHz = midiToHz(bar.chord[arpIdx]);
    arpPhase += arpHz / sr;
    final pianoEnv = (sixteenthFrac < 0.06 ? sixteenthFrac / 0.06 : 1.0) *
        math.exp(-sixteenthFrac * 2.3);
    final pianoGain = switch (bar.drive) {
      0 => 0.13,
      1 => 0.16,
      _ => 0.19,
    };
    final pianoTone = oscTriangle(arpPhase) * 0.52 +
        polyBlepSaw(arpPhase, arpHz, sr.toDouble()) * 0.24 +
        oscSine(arpPhase * 2.0) * 0.24;
    final arpSample = pianoTone * pianoGain * pianoEnv;

    // 4) Bajo eléctrico agresivo en corcheas/octavas
    final sixteenthGlobal = seqBarIdx * 16 + sixteenthInBar;
    if (sixteenthGlobal != lastSixteenthGlobal) {
      lastSixteenthGlobal = sixteenthGlobal;
      final cut = bar.drive >= 2 ? 960.0 : 680.0;
      bassFilter.setLowPass(sampleRate: sr.toDouble(), cutoffHz: cut, q: 1.2);
    }
    final octaveJump = (bar.drive >= 2 && sixteenthInBar.isOdd) ||
        (bar.drive == 1 && (sixteenthInBar % 4 == 2));
    final bassMidi = bar.bass + (octaveJump ? 12 : 0);
    final bassHz = midiToHz(bassMidi);
    bassPhase += bassHz / sr;
    subPhase += midiToHz(bar.bass - 12) / sr;
    final bassEnv = 0.68 + 0.32 * math.exp(-sixteenthFrac * 1.9);
    final rawBass = polyBlepSaw(bassPhase, bassHz, sr.toDouble()) * 0.42 +
        oscTriangle(bassPhase) * 0.34;
    final bassSample = (bassFilter.process(rawBass) +
            oscSine(subPhase) * 0.25) *
        bassEnv *
        0.72;

    // 5) Batería Touhou: bombo seco, caja marcada en 2 y 4, hi-hat rápido
    final beatFrac = beatInBar - beatInBar.floor();
    final beatIndex = beatInBar.floor();
    final isFillZone = bar.fillAtEnd && sixteenthInBar >= 12;

    double drumSample = 0.0;
    if (bar.drive >= 1 || beatIndex == 0 || beatIndex == 2) {
      if (beatFrac < 0.20) {
        final uK = beatFrac / 0.20;
        final kEnv = math.pow(1.0 - uK, 2.4).toDouble();
        final kFreq = 148.0 * math.pow(0.28, uK);
        final kLevel = bar.drive == 0 ? 0.24 : 0.40;
        drumSample += math.sin(kFreq * beatFrac * math.pi * 2.0) * kLevel * kEnv;
      }
    }

    final snareTrigger = (bar.drive >= 1 &&
            (beatIndex == 1 || beatIndex == 3) &&
            beatFrac < 0.17) ||
        (isFillZone && sixteenthFrac < 0.72);
    if (snareTrigger) {
      final sFrac = isFillZone ? sixteenthFrac : (beatFrac / 0.17);
      final sEnv = math.pow(1.0 - sFrac.clamp(0.0, 1.0), 2.1).toDouble();
      final sNoise = snareFilter.process(noise.next());
      final sBody = math.sin(195.0 * sFrac * math.pi * 2.0) * 0.34;
      drumSample += (sNoise * 0.72 + sBody) * (isFillZone ? 0.28 : 0.24) * sEnv;
    }

    if (bar.drive >= 1 &&
        sixteenthFrac < 0.34 &&
        (bar.drive == 2 || sixteenthInBar.isOdd)) {
      final hEnv = math.pow(1.0 - sixteenthFrac / 0.34, 1.6).toDouble();
      final hatLevel = sixteenthInBar % 4 == 2 ? 0.13 : 0.075;
      drumSample += hatFilter.process(noise.next()) * hatLevel * hEnv;
    }

    rhythmBus[i] = arpSample + bassSample + drumSample;
  }

  // Eco corto exclusivo sobre el bus melódico (sonido Touhou clásico)
  applyShortEcho(
    leadBus,
    sampleRate: sr,
    delaySec: 0.135,
    feedback: 0.30,
    wetMix: 0.28,
  );

  final rawBuf = Float64List(rawSamplesLen);
  for (int i = 0; i < rawSamplesLen; i++) {
    final mix = (leadBus[i] + rhythmBus[i]) * spec.masterGain * 1.48;
    rawBuf[i] = (mix / (1.0 + mix.abs() * 0.42)).clamp(-0.95, 0.95);
  }

  // Extraer tras compás de precalentamiento + wrap-around crossfade
  final out = Float64List(totalSamples);
  for (int i = 0; i < totalSamples; i++) {
    out[i] = rawBuf[warmupSamples + i];
  }
  for (int i = 0; i < crossfadeLen; i++) {
    final t = i / crossfadeLen;
    final tail = rawBuf[warmupSamples + totalSamples + i];
    out[i] = (out[i] * t + tail * (1.0 - t)).clamp(-0.95, 0.95);
  }
  // Micro-suavizado de 2 ms en la costura para garantizar 0 salto en bucle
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

// ===========================================================================
// EXPORTACIÓN MIDI MULTIPÌSTA (Canales 0, 1, 2 y 9)
// ===========================================================================
void _exportTrackMidi(
  _TrackSpec spec,
  String path, {
  bool forceTrumpetProgram = false,
}) {
  const ppq = 480;
  const ticksPerBar = ppq * 4;
  const eighthTicks = ppq ~/ 2;
  const sixteenthTicks = ppq ~/ 4;

  final metaTrack = MidiTrackBuilder()
    ..addMetaText(0, 0x03, spec.title)
    ..addTimeSignature44(0)
    ..addTempo(0, spec.bpm.round());

  final leadProgram = forceTrumpetProgram ? 56 : spec.voice.midiProgram;
  final leadTrack = MidiTrackBuilder()
    ..addMetaText(0, 0x03, 'Lead')
    ..addProgramChange(0, 0, leadProgram);

  final pianoTrack = MidiTrackBuilder()
    ..addMetaText(0, 0x03, 'Baroque Piano')
    ..addProgramChange(0, 1, 0);

  final bassTrack = MidiTrackBuilder()
    ..addMetaText(0, 0x03, 'Electric Bass')
    ..addProgramChange(0, 2, 33);

  final drumTrack = MidiTrackBuilder()
    ..addMetaText(0, 0x03, 'Drums');

  for (int b = 0; b < spec.bars.length; b++) {
    final bar = spec.bars[b];
    final barStart = b * ticksPerBar;

    // Canal 0: Lead
    int s = 0;
    while (s < 8) {
      final note = bar.lead[s];
      if (note > 0) {
        int span = 1;
        while (s + span < 8 && bar.lead[s + span] == -1) {
          span++;
        }
        leadTrack.addNote(
          tick: barStart + s * eighthTicks,
          durationTicks: (span * eighthTicks * 0.92).round(),
          channel: 0,
          pitch: note,
          velocity: 108,
        );
        s += span;
      } else {
        s++;
      }
    }

    // Canal 1: Piano en semicorcheas constantes
    for (int step = 0; step < 16; step++) {
      final pitch = bar.chord[_arpOrder[step] % bar.chord.length];
      pianoTrack.addNote(
        tick: barStart + step * sixteenthTicks,
        durationTicks: (sixteenthTicks * 0.85).round(),
        channel: 1,
        pitch: pitch,
        velocity: bar.drive == 0 ? 74 : 92,
      );
    }

    // Canal 2: Bajo agresivo en corcheas / octavas
    for (int e = 0; e < 8; e++) {
      final pitch = bar.bass + ((bar.drive >= 2 && e.isOdd) ? 12 : 0);
      bassTrack.addNote(
        tick: barStart + e * eighthTicks,
        durationTicks: (eighthTicks * 0.88).round(),
        channel: 2,
        pitch: pitch,
        velocity: 102,
      );
    }

    // Canal 9: Batería (36 Kick, 38 Snare en 2 y 4, 42 Hi-Hat rápido)
    for (int beat = 0; beat < 4; beat++) {
      final beatTick = barStart + beat * ppq;
      if (bar.drive >= 1 || beat == 0 || beat == 2) {
        drumTrack.addNote(
          tick: beatTick,
          durationTicks: sixteenthTicks,
          channel: 9,
          pitch: 36,
          velocity: 112,
        );
      }
      if (bar.drive >= 1 && (beat == 1 || beat == 3)) {
        drumTrack.addNote(
          tick: beatTick,
          durationTicks: sixteenthTicks,
          channel: 9,
          pitch: 38,
          velocity: 110,
        );
      }
    }
    for (int step = 0; step < 16; step++) {
      if (bar.drive >= 1 && (bar.drive == 2 || step.isOdd)) {
        drumTrack.addNote(
          tick: barStart + step * sixteenthTicks,
          durationTicks: sixteenthTicks ~/ 2,
          channel: 9,
          pitch: step % 4 == 2 ? 46 : 42,
          velocity: step % 4 == 2 ? 84 : 68,
        );
      }
      if (bar.fillAtEnd && step >= 12) {
        drumTrack.addNote(
          tick: barStart + step * sixteenthTicks,
          durationTicks: sixteenthTicks ~/ 2,
          channel: 9,
          pitch: 38,
          velocity: 96,
        );
      }
    }
  }

  writeMidiFile(
    path: path,
    ppq: ppq,
    tracks: [metaTrack, leadTrack, pianoTrack, bassTrack, drumTrack],
  );
}
