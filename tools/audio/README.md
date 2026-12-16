# Pipeline de Audio de Hypergrid (Estilo Touhou / ZUN)

Este directorio contiene las pistas MIDI exportadas automáticamente por el pipeline reproducible en Dart del proyecto:

- Generador principal en código fuente: [`../../tool/generate_audio.dart`](../../tool/generate_audio.dart)
- Utilidades DSP (filtros Biquad, envolventes ADSR, PolyBLEP, 44.1 kHz SFX / 22.05 kHz BGM): [`../../tool/audio/dsp_utils.dart`](../../tool/audio/dsp_utils.dart)
- Generador SFX 44.1 kHz (10 efectos): [`../../tool/audio/sfx_generator.dart`](../../tool/audio/sfx_generator.dart)
- Escritor MIDI multipista SMF Tipo 1: [`../../tool/audio/midi_writer.dart`](../../tool/audio/midi_writer.dart)

## Cómo regenerar todos los archivos `.wav` y `.mid`

```powershell
dart run tool/generate_audio.dart
```

Esto genera:
- **10 SFX en `assets/audio/`** (44.1 kHz, mono, 16-bit PCM).
- **13 BGM en `assets/audio/`** (`bgm_menu.wav`, `bgm_stage_1..6.wav`, `bgm_boss_1..6.wav`, 22.05 kHz, mono, 16-bit PCM con bucle continuo sin salto).
- **14 archivos MIDI en `tools/audio/midi/`**, incluyendo `boss_theme_base.mid` (172 BPM, menor armónica barroca, 4 compases de intro + 16 de loop principal con Canal 0 Trumpet 56, Canal 1 Piano 0, Canal 2 Electric Bass Finger 33 y Canal 9 Batería).

## Renderizado opcional con FluidSynth y SoundFont (`.sf2`)

Por defecto el juego no depende de archivos `.sf2` externos (ni de Python), ya que los `.wav` se sintetizan directamente con DSP puro en Dart.

Si en el futuro instalas `fluidsynth` y descargas un SoundFont GM (por ejemplo *SGM-v2.01.sf2* o *GeneralUser_GS.sf2*):

1. Coloca el archivo `.sf2` dentro de `tools/audio/soundfonts/` (por ejemplo `tools/audio/soundfonts/touhou.sf2`).
2. Convierte cualquier pista MIDI con:
   ```powershell
   fluidsynth -ni tools/audio/soundfonts/touhou.sf2 tools/audio/midi/boss_theme_base.mid -F tools/audio/boss_theme_base.wav -r 44100
   ```
