import 'dart:math';
import 'dart:typed_data';

/// The kinds of sound the built-in synthesiser can make.
enum Timbre {
  /// Wooden bar: bright attack, short ring.
  marimba,

  /// Soft bell: longer ring with an octave shimmer.
  bell,

  /// Hand drum: low thump that drops in pitch.
  drum,

  /// Shaker: a short burst of soft noise.
  shaker;

  static Timbre fromName(String name) => Timbre.values.firstWhere(
    (t) => t.name == name,
    orElse: () => throw FormatException('Unknown timbre "$name".'),
  );
}

/// Makes short instrument sounds in code, so music works offline with no
/// recorded files. Real recordings can replace these later.
abstract final class Synth {
  static const int sampleRate = 22050;

  static const Map<String, int> _semitones = {
    'C': -9,
    'D': -7,
    'E': -5,
    'F': -4,
    'G': -2,
    'A': 0,
    'B': 2,
  };

  /// Frequency in Hz of a note name such as `C5`, `F#4` or `Bb3` (A4 = 440).
  static double frequency(String note) {
    final match = RegExp(r'^([A-G])([#b]?)(-?\d)$').firstMatch(note);
    if (match == null) throw FormatException('Bad note "$note".');
    var semitone = _semitones[match[1]]!;
    if (match[2] == '#') semitone++;
    if (match[2] == 'b') semitone--;
    final octave = int.parse(match[3]!);
    return 440 * pow(2, (semitone + (octave - 4) * 12) / 12).toDouble();
  }

  /// Samples in the range -1..1 for one note.
  static Float64List samples(
    Timbre timbre, {
    double frequency = 440,
    double? seconds,
    int seed = 7,
  }) {
    final length = ((seconds ?? _defaultLength(timbre)) * sampleRate).round();
    final out = Float64List(length);
    final random = Random(seed);
    var phase = 0.0;
    for (var i = 0; i < length; i++) {
      final t = i / sampleRate;
      // 5 ms fade-in avoids a click at the start.
      final attack = min(1.0, t / 0.005);
      double v;
      switch (timbre) {
        case Timbre.marimba:
          v =
              sin(2 * pi * frequency * t) * exp(-t * 7) +
              0.25 * sin(2 * pi * frequency * 4 * t) * exp(-t * 30);
        case Timbre.bell:
          v =
              sin(2 * pi * frequency * t) * exp(-t * 3) +
              0.3 * sin(2 * pi * frequency * 2.0 * t) * exp(-t * 5);
        case Timbre.drum:
          // Pitch glides down from twice the note to the note.
          final f = frequency * (1 + exp(-t * 30));
          phase += 2 * pi * f / sampleRate;
          v = sin(phase) * exp(-t * 9);
        case Timbre.shaker:
          v = (random.nextDouble() * 2 - 1) * exp(-t * 25) * 0.6;
      }
      out[i] = (v * attack).clamp(-1.0, 1.0) * 0.8;
    }
    // Fade the last 10 ms to silence.
    final fade = min(length, sampleRate ~/ 100);
    for (var i = 0; i < fade; i++) {
      out[length - 1 - i] *= i / fade;
    }
    return out;
  }

  static double _defaultLength(Timbre timbre) => switch (timbre) {
    Timbre.marimba => 0.8,
    Timbre.bell => 1.4,
    Timbre.drum => 0.6,
    Timbre.shaker => 0.25,
  };

  /// A 16-bit mono PCM WAV file of [samples].
  static Uint8List wav(Float64List samples) {
    final dataBytes = samples.length * 2;
    final bytes = ByteData(44 + dataBytes);
    void ascii(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        bytes.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    ascii(0, 'RIFF');
    bytes.setUint32(4, 36 + dataBytes, Endian.little);
    ascii(8, 'WAVE');
    ascii(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little); // PCM
    bytes.setUint16(22, 1, Endian.little); // mono
    bytes.setUint32(24, sampleRate, Endian.little);
    bytes.setUint32(28, sampleRate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    ascii(36, 'data');
    bytes.setUint32(40, dataBytes, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      bytes.setInt16(44 + i * 2, (samples[i] * 32767).round(), Endian.little);
    }
    return bytes.buffer.asUint8List();
  }

  /// A ready-to-play WAV of one note. [volume] from 0 (silent) to 1 (full)
  /// makes quiet notes.
  static Uint8List note(Timbre timbre, String note, {double volume = 1}) {
    final out = samples(timbre, frequency: frequency(note));
    if (volume != 1) {
      final v = volume.clamp(0.0, 1.0);
      for (var i = 0; i < out.length; i++) {
        out[i] *= v;
      }
    }
    return wav(out);
  }
}
