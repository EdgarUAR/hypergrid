import 'dart:io';
import 'dart:typed_data';

/// Escritor estándar MIDI SMF Tipo 1 (cero dependencias externas) (MNT-19).
class MidiEvent {
  MidiEvent({required this.tick, required this.bytes});

  final int tick;
  final List<int> bytes;
}

class MidiTrackBuilder {
  final List<MidiEvent> _events = [];

  void addMetaText(int tick, int metaType, String text) {
    final utf = text.codeUnits;
    _events.add(
      MidiEvent(
        tick: tick,
        bytes: [0xFF, metaType, ..._encodeVlq(utf.length), ...utf],
      ),
    );
  }

  void addTempo(int tick, int bpm) {
    final mpq = (60000000 / bpm).round();
    _events.add(
      MidiEvent(
        tick: tick,
        bytes: [
          0xFF,
          0x51,
          0x03,
          (mpq >> 16) & 0xFF,
          (mpq >> 8) & 0xFF,
          mpq & 0xFF,
        ],
      ),
    );
  }

  void addTimeSignature44(int tick) {
    _events.add(
      MidiEvent(
        tick: tick,
        bytes: [0xFF, 0x58, 0x04, 0x04, 0x02, 24, 8],
      ),
    );
  }

  void addProgramChange(int tick, int channel, int program) {
    _events.add(
      MidiEvent(
        tick: tick,
        bytes: [0xC0 | (channel & 0x0F), program & 0x7F],
      ),
    );
  }

  void addNote({
    required int tick,
    required int durationTicks,
    required int channel,
    required int pitch,
    required int velocity,
  }) {
    final ch = channel & 0x0F;
    final p = pitch.clamp(0, 127);
    final v = velocity.clamp(1, 127);
    _events.add(MidiEvent(tick: tick, bytes: [0x90 | ch, p, v]));
    _events.add(
      MidiEvent(tick: tick + durationTicks, bytes: [0x80 | ch, p, 0]),
    );
  }

  Uint8List buildTrackBytes() {
    _events.sort((a, b) => a.tick.compareTo(b.tick));
    final out = BytesBuilder();
    int prevTick = 0;
    for (final ev in _events) {
      final delta = (ev.tick - prevTick).clamp(0, 0x0FFFFFFF);
      prevTick = ev.tick;
      out.add(_encodeVlq(delta));
      out.add(ev.bytes);
    }
    // Fin de pista obligatorio
    out.add(const [0x00, 0xFF, 0x2F, 0x00]);
    final body = out.toBytes();

    final header = ByteData(8);
    header.setUint8(0, 0x4D); // M
    header.setUint8(1, 0x54); // T
    header.setUint8(2, 0x72); // r
    header.setUint8(3, 0x6B); // k
    header.setUint32(4, body.length, Endian.big);

    final track = BytesBuilder();
    track.add(header.buffer.asUint8List());
    track.add(body);
    return track.toBytes();
  }

  static List<int> _encodeVlq(int value) {
    var v = value;
    final bytes = <int>[v & 0x7F];
    v >>= 7;
    while (v > 0) {
      bytes.add((v & 0x7F) | 0x80);
      v >>= 7;
    }
    return bytes.reversed.toList();
  }
}

void writeMidiFile({
  required String path,
  required int ppq,
  required List<MidiTrackBuilder> tracks,
}) {
  final file = File(path);
  if (!file.parent.existsSync()) {
    file.parent.createSync(recursive: true);
  }

  final out = BytesBuilder();
  final header = ByteData(14);
  header.setUint8(0, 0x4D); // M
  header.setUint8(1, 0x54); // T
  header.setUint8(2, 0x68); // h
  header.setUint8(3, 0x64); // d
  header.setUint32(4, 6, Endian.big);
  header.setUint16(8, 1, Endian.big); // Formato 1 (multipista)
  header.setUint16(10, tracks.length, Endian.big);
  header.setUint16(12, ppq, Endian.big);
  out.add(header.buffer.asUint8List());

  for (final t in tracks) {
    out.add(t.buildTrackBytes());
  }

  file.writeAsBytesSync(out.toBytes());
}
