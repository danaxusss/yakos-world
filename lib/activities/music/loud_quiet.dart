import 'dart:math';

import '../../profiles/age_band.dart';

/// How a drum beat is played.
enum Loudness {
  loud(1),
  quiet(0.25);

  const Loudness(this.volume);

  /// Volume of the drum note, from 0 to 1.
  final double volume;
}

/// How Mimi asks.
enum LoudQuietMode {
  /// Mimi says "Loud!" or "Quiet!"; the child plays that drum (ages 2–4).
  follow,

  /// Mimi plays one beat; the child plays it back on the right drum.
  listen,

  /// Mimi plays two or three beats; the child copies them in order.
  copy,
}

LoudQuietMode loudQuietModeFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers || AgeBand.curiousMinds => LoudQuietMode.follow,
  AgeBand.youngLearners => LoudQuietMode.listen,
  AgeBand.brightStars => LoudQuietMode.copy,
};

enum LoudQuietOutcome {
  /// The whole pattern is played: praise, then the next round.
  correct,

  /// The right beat, and more to come.
  good,

  /// Another drum: Mimi plays the pattern again. Never a failure.
  tryAgain,

  /// Toddler mode: another drum just makes its sound and nothing is lost.
  explored,

  /// The round is already solved.
  ignored,
}

/// Game logic of "Loud and quiet": a few rounds; each asks for one beat (or
/// a short pattern) on the loud drum or the quiet drum.
class LoudQuietSession {
  LoudQuietSession({
    required this.mode,
    this.totalRounds = 5,
    this.errorless = false,
    Random? random,
  }) : assert(totalRounds > 0),
       _random = random ?? Random() {
    _pattern = _makePattern();
  }

  final LoudQuietMode mode;
  final int totalRounds;
  final bool errorless;
  final Random _random;
  late List<Loudness> _pattern;
  int _round = 0;
  int _progress = 0;
  int _finished = 0;
  int wrongTaps = 0;
  final List<Loudness> _history = [];

  /// The beats to play this round, in order.
  List<Loudness> get pattern => List.unmodifiable(_pattern);

  /// How many beats of the pattern the child has played.
  int get progress => _progress;
  int get roundIndex => _round;
  int get finishedRounds => _finished;
  bool get isSolved => _progress >= _pattern.length;
  bool get isFinished => _finished >= totalRounds;

  /// The beat to play now.
  Loudness get expected => _pattern[min(_progress, _pattern.length - 1)];

  LoudQuietOutcome tap(Loudness drum) {
    if (isSolved || isFinished) return LoudQuietOutcome.ignored;
    if (drum == expected) {
      _progress++;
      if (!isSolved) return LoudQuietOutcome.good;
      _finished++;
      return LoudQuietOutcome.correct;
    }
    wrongTaps++;
    if (errorless) return LoudQuietOutcome.explored;
    _progress = 0;
    return LoudQuietOutcome.tryAgain;
  }

  /// Starts the next round. Call once the round is solved.
  void next() {
    assert(isSolved, 'Play the pattern first.');
    if (isFinished) return;
    _round++;
    _progress = 0;
    wrongTaps = 0;
    _pattern = _makePattern();
  }

  List<Loudness> _makePattern() {
    if (mode != LoudQuietMode.copy) {
      // One beat; never the same one three times running.
      var beat = Loudness.values[_random.nextInt(2)];
      final n = _history.length;
      if (n >= 2 && _history[n - 1] == beat && _history[n - 2] == beat) {
        beat = beat == Loudness.loud ? Loudness.quiet : Loudness.loud;
      }
      _history.add(beat);
      return [beat];
    }
    // Two beats in early rounds, three later, always with both drums.
    final length = _round < 2 ? 2 : 3;
    while (true) {
      final beats = [
        for (var i = 0; i < length; i++) Loudness.values[_random.nextInt(2)],
      ];
      if (beats.toSet().length == 2) return beats;
    }
  }
}
