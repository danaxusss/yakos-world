import 'dart:math';

import '../../content/colors_pack.dart';
import '../tap_choice/tap_choice_session.dart' show TapOutcome;
import 'shapes_pack.dart';

/// What a round asks for.
enum QuizMode { color, shape }

/// One thing on the board: a shape in a colour.
class ColorShape {
  const ColorShape(this.color, this.shape);

  final ColorItem color;
  final ShapeItem shape;

  String get id => '${color.id}-${shape.id}';
}

class ColorShapeRound {
  ColorShapeRound({
    required this.mode,
    required this.target,
    required this.choices,
  });

  final QuizMode mode;
  final ColorShape target;
  final List<ColorShape> choices;
  int wrongTaps = 0;

  /// Right answer for this round's question?
  bool matches(ColorShape choice) => switch (mode) {
    QuizMode.color => choice.color.id == target.color.id,
    QuizMode.shape => choice.shape.id == target.shape.id,
  };
}

/// "Where is red?" / "Where is the star?": rounds take turns through [modes],
/// asking for a colour (every choice the same shape) or a shape (every choice
/// the same colour), so only one answer can be right.
class ColorShapeSession {
  ColorShapeSession({
    required List<ColorItem> colors,
    required List<ShapeItem> shapes,
    required this.choiceCount,
    this.totalRounds = 6,
    this.errorless = false,
    this.modes = QuizMode.values,
    Random? random,
  }) : assert(choiceCount >= 2),
       assert(modes.isNotEmpty),
       assert(colors.length >= choiceCount && shapes.length >= choiceCount),
       _colors = colors,
       _shapes = shapes,
       _random = random ?? Random() {
    _current = _makeRound();
  }

  final List<ColorItem> _colors;
  final List<ShapeItem> _shapes;
  final Random _random;
  final int choiceCount;
  final int totalRounds;
  final bool errorless;
  final List<QuizMode> modes;
  late ColorShapeRound _current;
  int _roundIndex = 0;
  int _finished = 0;
  bool _solved = false;

  ColorShapeRound get current => _current;
  int get finishedRounds => _finished;
  bool get isFinished => _finished >= totalRounds;

  TapOutcome tap(ColorShape choice) {
    if (_solved || isFinished) return TapOutcome.ignored;
    if (_current.matches(choice)) {
      _solved = true;
      _finished++;
      return TapOutcome.correct;
    }
    _current.wrongTaps++;
    return errorless ? TapOutcome.explored : TapOutcome.tryAgain;
  }

  void next() {
    assert(_solved, 'Solve the current round first.');
    if (isFinished) return;
    _roundIndex++;
    _solved = false;
    _current = _makeRound();
  }

  List<T> _pick<T>(List<T> pool, int count) =>
      ([...pool]..shuffle(_random)).take(count).toList();

  ColorShapeRound _makeRound() {
    final mode = modes[_roundIndex % modes.length];
    final List<ColorShape> choices;
    if (mode == QuizMode.color) {
      final shape = _shapes[_random.nextInt(_shapes.length)];
      choices = [
        for (final c in _pick(_colors, choiceCount)) ColorShape(c, shape),
      ];
    } else {
      final color = _colors[_random.nextInt(_colors.length)];
      choices = [
        for (final s in _pick(_shapes, choiceCount)) ColorShape(color, s),
      ];
    }
    return ColorShapeRound(
      mode: mode,
      target: choices[_random.nextInt(choices.length)],
      choices: choices,
    );
  }
}
