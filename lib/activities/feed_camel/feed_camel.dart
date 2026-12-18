import 'dart:math';

import '../../profiles/age_band.dart';

/// How many dates Jamal can ask for, per age band.
({int min, int max}) feedCamelRange(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => (min: 1, max: 3),
  AgeBand.curiousMinds => (min: 1, max: 5),
  AgeBand.youngLearners => (min: 2, max: 10),
  AgeBand.brightStars => (min: 5, max: 12),
};

/// Most dates on the tray.
const int trayMax = 15;

enum FeedOutcome {
  /// A date went into the bowl.
  added,

  /// The tray is empty: nothing to add.
  empty,

  /// A date went back to the tray.
  removed,

  /// Just the right number: Jamal eats. The round is solved.
  fed,

  /// Not enough yet: "More, please!" Never a failure.
  tooFew,

  /// Too many: "Oh, too many!" Take one back.
  tooMany,

  /// The round is solved, or the move does not apply.
  ignored,
}

/// Game logic of "Feed Jamal": put the number of dates Jamal asks for into
/// his bowl, one tap per date, counted aloud.
///
/// Ages 2–4 play errorless: Jamal eats as soon as the bowl holds the right
/// number, so every tap is a good tap. From age 4 the child counts, takes
/// dates back if needed, then gives the bowl.
class FeedCamelSession {
  FeedCamelSession({required this.band, this.totalRounds = 5, Random? random})
    : assert(totalRounds > 0),
      _random = random ?? Random() {
    _target = _pickTarget(null);
  }

  final AgeBand band;
  final int totalRounds;
  final Random _random;
  late int _target;
  int _inBowl = 0;
  int _roundIndex = 0;
  int _finished = 0;
  int _wrongGives = 0;
  bool _solved = false;

  /// Jamal eats by himself once the count is right (ages 2–4).
  bool get autoFeed =>
      band == AgeBand.littleExplorers || band == AgeBand.curiousMinds;

  int get target => _target;
  int get inBowl => _inBowl;
  int get roundIndex => _roundIndex;
  int get finishedRounds => _finished;
  bool get isSolved => _solved;
  bool get isFinished => _finished >= totalRounds;
  bool get firstTry => _wrongGives == 0;

  /// Dates on the tray at the start of the round: a few more than needed
  /// once children count by themselves.
  int get trayCount => min(trayMax, _target + (autoFeed ? 1 : 3));

  int get onTray => trayCount - _inBowl;

  int _pickTarget(int? previous) {
    final r = feedCamelRange(band);
    final options = [
      for (var n = r.min; n <= r.max; n++)
        if (n != previous) n,
    ];
    return options[_random.nextInt(options.length)];
  }

  /// Moves a date from the tray to the bowl.
  FeedOutcome add() {
    if (_solved || isFinished) return FeedOutcome.ignored;
    if (onTray == 0) return FeedOutcome.empty;
    _inBowl++;
    if (autoFeed && _inBowl == _target) return _fed();
    return FeedOutcome.added;
  }

  /// Moves a date from the bowl back to the tray.
  FeedOutcome takeBack() {
    if (_solved || isFinished || _inBowl == 0) return FeedOutcome.ignored;
    _inBowl--;
    return FeedOutcome.removed;
  }

  /// Gives the bowl to Jamal (from age 4).
  FeedOutcome give() {
    if (_solved || isFinished) return FeedOutcome.ignored;
    if (_inBowl == _target) return _fed();
    _wrongGives++;
    return _inBowl < _target ? FeedOutcome.tooFew : FeedOutcome.tooMany;
  }

  FeedOutcome _fed() {
    _solved = true;
    _finished++;
    return FeedOutcome.fed;
  }

  /// Starts the next round. Call once Jamal has eaten.
  void next() {
    assert(_solved, 'Feed Jamal first.');
    if (isFinished) return;
    _roundIndex++;
    _solved = false;
    _inBowl = 0;
    _wrongGives = 0;
    _target = _pickTarget(_target);
  }
}
