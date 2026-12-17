import 'dart:math';

import '../../learning/adaptive_difficulty.dart';
import '../tap_choice/tap_choice_session.dart';
import 'picture_puzzle.dart';

/// Makes a puzzle for a difficulty level (1–3).
typedef PuzzleMaker = PicturePuzzle Function(int level, Random random);

/// Game logic of the picture-choice template, free of UI: rounds of
/// puzzles, gentle retries and adaptive difficulty, as in the tap-choice
/// template.
class PictureChoiceSession {
  PictureChoiceSession({
    required this.makePuzzle,
    required this.totalRounds,
    AdaptiveDifficulty difficulty = const AdaptiveDifficulty(),
    this.errorless = false,
    Random? random,
  }) : assert(totalRounds > 0),
       _difficulty = errorless ? const AdaptiveDifficulty() : difficulty,
       _random = random ?? Random() {
    _current = makePuzzle(_difficulty.level, _random);
  }

  final PuzzleMaker makePuzzle;
  final int totalRounds;

  /// Toddler mode (ages 2–3): no "try again"; every tap is a good tap and
  /// the level stays at its lowest.
  final bool errorless;
  final Random _random;
  AdaptiveDifficulty _difficulty;
  late PicturePuzzle _current;
  int _roundIndex = 0;
  int _wrongTaps = 0;
  bool _solved = false;
  int _finished = 0;

  PicturePuzzle get current => _current;
  int get roundIndex => _roundIndex;
  AdaptiveDifficulty get difficulty => _difficulty;
  bool get isSolved => _solved;
  bool get isFinished => _finished >= totalRounds;

  /// The child's first tap in this round was the right one.
  bool get firstTry => _wrongTaps == 0;

  TapOutcome tap(int index) {
    if (_solved || isFinished) return TapOutcome.ignored;
    if (index == _current.answer) {
      _solved = true;
      _finished++;
      if (!errorless) _difficulty = _difficulty.afterRound(win: firstTry);
      return TapOutcome.correct;
    }
    _wrongTaps++;
    return errorless ? TapOutcome.explored : TapOutcome.tryAgain;
  }

  /// Starts the next round. Call after a correct tap.
  void next() {
    assert(_solved, 'Solve the current round first.');
    if (isFinished) return;
    _roundIndex++;
    _solved = false;
    _wrongTaps = 0;
    _current = makePuzzle(_difficulty.level, _random);
  }
}
