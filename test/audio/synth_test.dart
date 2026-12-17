import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/audio/synth.dart';

void main() {
  test('note names map to the right frequency', () {
    expect(Synth.frequency('A4'), closeTo(440, 0.01));
    expect(Synth.frequency('A5'), closeTo(880, 0.01));
    expect(Synth.frequency('C4'), closeTo(261.63, 0.01));
    expect(Synth.frequency('F#4'), closeTo(369.99, 0.01));
    expect(Synth.frequency('Bb3'), closeTo(233.08, 0.01));
    expect(() => Synth.frequency('H2'), throwsFormatException);
  });

  test('every timbre stays in range and ends in silence', () {
    for (final timbre in Timbre.values) {
      final s = Synth.samples(timbre, frequency: 523.25);
      expect(s, isNotEmpty);
      expect(s.every((v) => v >= -1 && v <= 1), isTrue, reason: timbre.name);
      expect(s.first.abs(), lessThan(0.01), reason: '${timbre.name} start');
      expect(s.last.abs(), lessThan(0.01), reason: '${timbre.name} end');
      expect(
        s.map((v) => v.abs()).reduce((a, b) => a > b ? a : b),
        greaterThan(0.1),
        reason: '${timbre.name} is audible',
      );
    }
  });

  test('wav has a valid 16-bit mono header', () {
    final samples = Float64List.fromList([0, 0.5, -0.5, 1]);
    final bytes = Synth.wav(samples);
    final data = ByteData.sublistView(bytes);
    expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
    expect(data.getUint16(22, Endian.little), 1);
    expect(data.getUint32(24, Endian.little), Synth.sampleRate);
    expect(data.getUint32(40, Endian.little), 8);
    expect(bytes.length, 44 + 8);
    expect(data.getInt16(46, Endian.little), 16384);
  });
}
