import 'dart:math';

import '../../content/letter_sounds_pack.dart';
import '../../learning/adaptive_difficulty.dart';

/// One round: a target letter and the letters the child chooses from.
class TapChoiceRound<T extends ChoiceItem> {
  TapChoiceRound({required this.target, required this.choices})
    : assert(choices.contains(target));

  final T target;
  final List<T> choices;
  int wrongTaps = 0;

  /// The child's first tap was the right one.
  bool get firstTry => wrongTaps == 0;
}

enum TapOutcome {
  /// Right letter: celebrate, then move on.
  correct,

  /// Another letter: gentle wobble and the sound again. Never a failure.
  tryAgain,

  /// Toddler mode: another letter is popped and named. Still a good tap.
  explored,

  /// The round is already solved; the tap is ignored.
  ignored,
}

/// The game logic of the "tap the right choice" template, free of any UI so it
/// can be tested and reused by other activities (numbers, shapes, ...).
class TapChoiceSession<T extends ChoiceItem> {
  TapChoiceSession({
    required List<T> items,
    required this.totalRounds,
    this._difficulty = const AdaptiveDifficulty(),
    this.errorless = false,
    Random? random,
  }) : assert(items.length >= 2),
       assert(totalRounds > 0),
       _items = List.unmodifiable(items),
       _random = random ?? Random() {
    if (errorless) _difficulty = const AdaptiveDifficulty();
    _current = _makeRound(previous: null);
  }

  final List<T> _items;
  final Random _random;
  final int totalRounds;

  /// Toddler mode (ages 2–3): no "try again". Tapping another letter pops it
  /// and names it; the difficulty stays at its lowest level.
  final bool errorless;
  AdaptiveDifficulty _difficulty;
  late TapChoiceRound<T> _current;
  int _roundIndex = 0;
  bool _solved = false;
  final List<TapChoiceRound<T>> _finished = [];

  TapChoiceRound<T> get current => _current;
  int get roundIndex => _roundIndex;
  AdaptiveDifficulty get difficulty => _difficulty;
  bool get isSolved => _solved;
  bool get isFinished => _finished.length >= totalRounds;
  List<TapChoiceRound<T>> get finishedRounds => List.unmodifiable(_finished);

  TapOutcome tap(T choice) {
    if (_solved || isFinished) return TapOutcome.ignored;
    if (choice.id == _current.target.id) {
      _solved = true;
      _finished.add(_current);
      if (!errorless) {
        _difficulty = _difficulty.afterRound(win: _current.firstTry);
      }
      return TapOutcome.correct;
    }
    _current.wrongTaps++;
    return errorless ? TapOutcome.explored : TapOutcome.tryAgain;
  }

  /// Starts the next round. Call after a correct tap.
  void next() {
    assert(_solved, 'Solve the current round first.');
    if (isFinished) return;
    _roundIndex++;
    _solved = false;
    _current = _makeRound(previous: _current.target);
  }

  TapChoiceRound<T> _makeRound({required T? previous}) {
    final pool = [..._items];
    // Avoid asking for the same letter twice in a row.
    final targets = pool.where((i) => i.id != previous?.id).toList();
    final target = targets[_random.nextInt(targets.length)];
    final others = pool.where((i) => i.id != target.id).toList()
      ..shuffle(_random);
    final count = min(_difficulty.choices, _items.length);
    final choices = [target, ...others.take(count - 1)]..shuffle(_random);
    return TapChoiceRound<T>(target: target, choices: choices);
  }
}
