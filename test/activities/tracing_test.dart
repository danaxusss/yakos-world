import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/tracing/tracing.dart';
import 'package:yakos_world/profiles/age_band.dart';

List<Offset> line(Offset a, Offset b, [int n = 10]) => [
  for (var i = 0; i <= n; i++) Offset.lerp(a, b, i / n)!,
];

final twoStrokes = TraceItem(
  id: 't',
  glyph: 'T',
  say: 't',
  strokes: [
    line(const Offset(0.1, 0.1), const Offset(0.9, 0.1)),
    line(const Offset(0.5, 0.1), const Offset(0.5, 0.9)),
  ],
);

/// Drags along [pts] in small steps; returns how many strokes completed.
int drag(TraceSession s, List<Offset> pts) {
  var completed = 0;
  s.down(pts.first);
  for (var i = 1; i < pts.length; i++) {
    for (var k = 1; k <= 4; k++) {
      if (s.move(Offset.lerp(pts[i - 1], pts[i], k / 4)!)) completed++;
    }
  }
  s.up();
  return completed;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('following both strokes in order finishes the item', () {
    final s = TraceSession(twoStrokes, tolerance: 0.1);
    expect(drag(s, twoStrokes.strokes[0]), 1);
    expect(s.isDone, isFalse);
    expect(s.progress, closeTo(0.5, 0.01));
    expect(drag(s, twoStrokes.strokes[1]), 1);
    expect(s.isDone, isTrue);
    expect(s.progress, 1);
  });

  test('a slightly wobbly finger still counts', () {
    final s = TraceSession(twoStrokes, tolerance: 0.1);
    final wobbly = [
      for (final (i, p) in twoStrokes.strokes[0].indexed)
        p + Offset(0, i.isEven ? 0.04 : -0.04),
    ];
    expect(drag(s, wobbly), 1);
  });

  test('starting away from the bead does nothing', () {
    final s = TraceSession(twoStrokes, tolerance: 0.1);
    final from = line(const Offset(0.9, 0.9), const Offset(0.1, 0.9));
    expect(drag(s, from), 0);
    expect(s.progress, 0);
  });

  test('going far off the path stops progress until the bead is touched', () {
    final s = TraceSession(twoStrokes, tolerance: 0.1);
    s.down(const Offset(0.1, 0.1));
    s.move(const Offset(0.2, 0.1));
    final before = s.progress;
    s.move(const Offset(0.3, 0.7));
    s.move(const Offset(0.9, 0.1));
    expect(s.progress, before);
    expect(s.isDone, isFalse);
  });

  test('tolerance is widest for the youngest', () {
    final t = AgeBand.values.map(toleranceFor).toList();
    for (var i = 1; i < t.length; i++) {
      expect(t[i], lessThan(t[i - 1]));
    }
  });

  test('rejects points outside 0..1', () {
    expect(
      () => TraceItem.fromJson({
        'id': 'x',
        'glyph': 'x',
        'say': 'x',
        'strokes': [
          [
            [0, 0],
            [1.5, 0],
          ],
        ],
      }),
      throwsFormatException,
    );
  });

  test('numbers pack loads and each stroke is traceable', () async {
    final pack = await TracePack.load('numbers');
    expect(pack.items.map((i) => i.id), ['1', '2', '3', '4', '5']);
    for (final item in pack.items) {
      final s = TraceSession(item, tolerance: 0.1);
      for (final stroke in item.strokes) {
        drag(s, stroke);
      }
      expect(s.isDone, isTrue, reason: item.id);
    }
  });

  group('pickTraceRound', () {
    test('plays the whole pack without rounds', () {
      expect(pickTraceRound(4), [0, 1, 2, 3]);
    });
    test('starts at the first unmastered item', () {
      expect(pickTraceRound(26, rounds: 5, firstUnmastered: 7), [
        7,
        8,
        9,
        10,
        11,
      ]);
    });
    test('wraps to the start near the end of the pack', () {
      expect(pickTraceRound(6, rounds: 3, firstUnmastered: 5), [5, 0, 1]);
    });
    test('reviews from the start when all are mastered', () {
      expect(pickTraceRound(6, rounds: 2, firstUnmastered: -1), [0, 1]);
    });
    test('never repeats when rounds exceed the pack', () {
      expect(pickTraceRound(3, rounds: 5, firstUnmastered: 1), [0, 1, 2]);
    });
  });

  group('glyph guide', () {
    const item = TraceItem(
      id: 'l',
      glyph: 'l',
      say: 'l',
      strokes: [
        [Offset(0.5, 0.2), Offset(0.5, 0.8)],
        [Offset(0.4, 0.8), Offset(0.6, 0.8)],
      ],
    );

    test('strokeBounds wraps every point', () {
      expect(strokeBounds(item), const Rect.fromLTRB(0.4, 0.2, 0.6, 0.8));
    });

    test('a tall glyph is scaled to the strokes height and centred', () {
      const ink = Rect.fromLTWH(10, 20, 40, 100);
      const target = Rect.fromLTRB(100, 50, 200, 350);
      final fit = fitGlyphToStrokes(ink, target);
      expect(fit.scale, closeTo(3, 1e-9));
      Offset place(Offset p) => p * fit.scale + fit.offset;
      expect(place(ink.topCenter).dy, closeTo(target.top, 1e-9));
      expect(place(ink.bottomCenter).dy, closeTo(target.bottom, 1e-9));
      expect(place(ink.center).dx, closeTo(target.center.dx, 1e-9));
    });

    test('a wide, flat stroke set fits by width', () {
      const ink = Rect.fromLTWH(0, 0, 50, 10);
      const target = Rect.fromLTRB(0, 100, 200, 110);
      final fit = fitGlyphToStrokes(ink, target);
      expect(fit.scale, closeTo(4, 1e-9));
    });

    test('an empty glyph leaves the canvas alone', () {
      final fit = fitGlyphToStrokes(Rect.zero, const Rect.fromLTRB(0, 0, 1, 1));
      expect(fit.scale, 1);
      expect(fit.offset, Offset.zero);
    });
  });
}
