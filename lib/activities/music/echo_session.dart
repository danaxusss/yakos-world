import 'dart:math';

import '../../profiles/age_band.dart';

/// How long tunes are and how many bars are used, per age band.
class EchoLevel {
  const EchoLevel({
    required this.bars,
    required this.startLength,
    required this.maxLength,
  });

  final int bars;
  final int startLength;
  final int maxLength;

  static EchoLevel forBand(AgeBand band) => switch (band) {
    AgeBand.littleExplorers => const EchoLevel(
      bars: 3,
      startLength: 1,
      maxLength: 2,
    ),
    AgeBand.curiousMinds => const EchoLevel(
      bars: 4,
      startLength: 2,
      maxLength: 3,
    ),
    AgeBand.youngLearners => const EchoLevel(
      bars: 5,
      startLength: 3,
      maxLength: 4,
    ),
    AgeBand.brightStars => const EchoLevel(
      bars: 6,
      startLength: 3,
      maxLength: 6,
    ),
  };
}

enum EchoOutcome {
  /// Right note; more to come.
  good,

  /// Right note and the whole tune is copied.
  tuneDone,

  /// Another note: Yako plays the tune again from the start. No failure.
  listenAgain,

  /// Toddler mode: another note just plays; the right bar keeps glowing.
  explored,

  /// Not the child's turn, or the activity is over.
  ignored,
}

/// Game logic of "copy the tune": Yako plays notes, the child plays them back.
/// Tunes grow by one note after a first-try success.
class EchoSession {
  EchoSession({
    required this.level,
    this.totalRounds = 5,
    this.errorless = false,
    Random? random,
  }) : assert(level.bars >= 2),
       _random = random ?? Random(),
       _length = level.startLength {
    _newTune();
  }

  final EchoLevel level;
  final int totalRounds;
  final bool errorless;
  final Random _random;
  int _length;
  late List<int> _tune;
  int _progress = 0;
  int _mistakes = 0;
  int _finished = 0;

  List<int> get tune => List.unmodifiable(_tune);
  int get progress => _progress;
  int get finishedRounds => _finished;
  bool get isFinished => _finished >= totalRounds;

  /// The bar the child should tap next (for the toddler hint).
  int? get expected => isFinished ? null : _tune[_progress];

  void _newTune() {
    _progress = 0;
    _mistakes = 0;
    _tune = [];
    for (var i = 0; i < _length; i++) {
      int bar;
      do {
        bar = _random.nextInt(level.bars);
        // No note three times in a row: tunes stay tuneful.
      } while (i >= 2 && bar == _tune[i - 1] && bar == _tune[i - 2]);
      _tune.add(bar);
    }
  }

  EchoOutcome tap(int bar) {
    if (isFinished || bar < 0 || bar >= level.bars) return EchoOutcome.ignored;
    if (bar != _tune[_progress]) {
      if (errorless) return EchoOutcome.explored;
      _mistakes++;
      _progress = 0;
      return EchoOutcome.listenAgain;
    }
    _progress++;
    if (_progress < _tune.length) return EchoOutcome.good;
    _finished++;
    if (_mistakes == 0) _length = min(_length + 1, level.maxLength);
    if (!isFinished) _newTune();
    return EchoOutcome.tuneDone;
  }
}
