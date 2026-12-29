import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/audio/sfx_limiter.dart';
import 'package:yakos_world/audio/sounds.dart';

void main() {
  late SfxLimiter limiter;
  setUp(() => limiter = SfxLimiter());

  Sfx? at(int ms, Sfx sfx) => withClock(
    Clock.fixed(DateTime(2027).add(Duration(milliseconds: ms))),
    () => limiter.admit(sfx),
  );

  test('one tap never plays the same reward twice', () {
    expect(at(0, Sfx.correct), Sfx.correct);
    expect(at(5, Sfx.correct), isNull);
  });

  test('a repeated giggle becomes a soft tap until it has rested', () {
    expect(at(0, Sfx.giggle), Sfx.giggle);
    expect(at(1000, Sfx.giggle), Sfx.tap);
    expect(at(5000, Sfx.giggle), Sfx.tap);
    expect(at(6000, Sfx.giggle), Sfx.giggle);
  });

  test('a finished game plays one fanfare, not a fanfare and a star', () {
    expect(at(0, Sfx.correct), Sfx.correct);
    expect(at(10, Sfx.celebrate), Sfx.celebrate, reason: 'bigger wins');
    expect(at(200, Sfx.star), isNull);
    expect(at(4000, Sfx.correct), Sfx.correct);
  });

  test('right answers at a normal pace all sound', () {
    for (var i = 0; i < 5; i++) {
      expect(at(i * 1000, Sfx.correct), Sfx.correct);
    }
  });

  test('plain taps are never held back', () {
    expect(at(0, Sfx.tap), Sfx.tap);
    expect(at(1, Sfx.tap), Sfx.tap);
  });

  test('a device clock set back does not silence sounds', () {
    expect(at(100000, Sfx.giggle), Sfx.giggle);
    expect(at(0, Sfx.giggle), Sfx.giggle);
  });
}
