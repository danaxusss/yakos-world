import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/shapes/color_shape_screen.dart';
import 'package:yakos_world/activities/shapes/color_shape_session.dart';
import 'package:yakos_world/activities/shapes/shape_painter.dart';
import 'package:yakos_world/activities/shapes/shapes_pack.dart';
import 'package:yakos_world/activities/tap_choice/tap_choice_session.dart';
import 'package:yakos_world/content/colors_pack.dart';
import 'package:yakos_world/profiles/age_band.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ColorsPack colors;
  late ShapesPack shapes;

  setUpAll(() async {
    colors = await ColorsPack.load();
    shapes = await ShapesPack.load();
  });

  ColorShapeSession session({int choices = 3, bool errorless = false}) =>
      ColorShapeSession(
        colors: colors.items,
        shapes: shapes.items,
        choiceCount: choices,
        errorless: errorless,
        random: Random(5),
      );

  test('every round has exactly one right answer', () {
    for (var seed = 0; seed < 40; seed++) {
      final s = ColorShapeSession(
        colors: colors.items,
        shapes: shapes.items,
        choiceCount: 4,
        totalRounds: 4,
        random: Random(seed),
      );
      while (true) {
        final r = s.current;
        expect(r.choices.where(r.matches).length, 1);
        expect(r.choices.length, 4);
        expect(s.tap(r.target), TapOutcome.correct);
        if (s.isFinished) break;
        s.next();
      }
    }
  });

  test('rounds take turns: colour, then shape', () {
    final s = session();
    expect(s.current.mode, QuizMode.color);
    s.tap(s.current.target);
    s.next();
    expect(s.current.mode, QuizMode.shape);
  });

  test('colour-only sessions ask only for colours, on one shape per round', () {
    final s = ColorShapeSession(
      colors: colors.items,
      shapes: shapes.items,
      choiceCount: 3,
      modes: const [QuizMode.color],
      random: Random(9),
    );
    for (var i = 0; i < 3; i++) {
      expect(s.current.mode, QuizMode.color);
      expect(s.current.choices.map((c) => c.shape.id).toSet().length, 1);
      s.tap(s.current.target);
      s.next();
    }
  });

  test('a wrong tap is a gentle try again, or a free tap for toddlers', () {
    final s = session();
    final wrong = s.current.choices.firstWhere((c) => !s.current.matches(c));
    expect(s.tap(wrong), TapOutcome.tryAgain);
    expect(s.current.wrongTaps, 1);
    final t = session(errorless: true);
    final other = t.current.choices.firstWhere((c) => !t.current.matches(c));
    expect(t.tap(other), TapOutcome.explored);
  });

  test('every shape is drawable and named in each language', () {
    expect(shapes.items.map((s) => s.kind).toSet(), ShapeKind.values.toSet());
    for (final item in shapes.items) {
      final bounds = shapePath(item.kind, 100).getBounds();
      expect(bounds.width, greaterThan(40), reason: item.id);
      expect(bounds.left, greaterThanOrEqualTo(0));
      expect(bounds.right, lessThanOrEqualTo(100));
      for (final lang in ['en', 'ar', 'fr']) {
        expect(item.words[lang], isNotEmpty);
        expect(item.definite[lang], isNotEmpty);
      }
    }
    for (final c in colors.items) {
      expect(c.definite.keys, containsAll(['en', 'ar', 'fr']), reason: c.id);
    }
  });

  test('more choices for older children', () {
    final counts = AgeBand.values.map(shapeChoicesFor).toList();
    expect(counts.first, 2);
    for (var i = 1; i < counts.length; i++) {
      expect(counts[i], greaterThanOrEqualTo(counts[i - 1]));
    }
    expect(counts.last, lessThanOrEqualTo(shapes.items.length));
  });
}
