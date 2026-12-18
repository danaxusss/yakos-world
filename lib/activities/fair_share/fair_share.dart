import 'dart:math';

import '../../profiles/age_band.dart';

/// The ways a round of "Fair share" can be set up for [band]: how many
/// plates, and how many dates in all. Every total splits evenly.
List<({int plates, int total})> fairShareRounds(AgeBand band) => switch (band) {
  AgeBand.brightStars => [
    for (var total = 4; total <= 12; total += 2) (plates: 2, total: total),
    for (var total = 6; total <= 12; total += 3) (plates: 3, total: total),
  ],
  // The game opens at ages 4–6; younger bands get the same easy rounds.
  _ => [for (var total = 2; total <= 8; total += 2) (plates: 2, total: total)],
};

enum ShareOutcome {
  /// A date went from the tray onto a plate.
  added,

  /// A date went from a plate back to the tray.
  removed,

  /// The tray is empty and every plate holds the same: the round is solved.
  fair,

  /// The tray is empty but the plates differ: "Hmm, is it fair?" Never a
  /// failure; the child moves dates back and tries again.
  notFair,

  /// The round is solved, or the move does not apply.
  ignored,
}

/// Game logic of "Fair share": share the dates on the tray between two or
/// three friends' plates so that everyone has the same.
///
/// Tapping a plate moves one date onto it; tapping a date on a plate puts it
/// back on the tray. Once the tray is empty the plates are checked.
class FairShareSession {
  FairShareSession({required this.band, this.totalRounds = 5, Random? random})
    : assert(totalRounds > 0),
      _random = random ?? Random() {
    _setUp(null);
  }

  final AgeBand band;
  final int totalRounds;
  final Random _random;
  late int _total;
  late List<int> _plates;
  int _roundIndex = 0;
  int _finished = 0;
  int _unfairTries = 0;
  bool _solved = false;

  /// All the dates of this round.
  int get total => _total;

  /// How many friends share the dates.
  int get plateCount => _plates.length;

  /// Dates on each plate, in plate order.
  List<int> get plates => List.unmodifiable(_plates);

  /// Dates still on the tray.
  int get onTray => _total - _plates.fold(0, (a, b) => a + b);

  /// What every friend gets in a fair share.
  int get share => _total ~/ plateCount;

  int get roundIndex => _roundIndex;
  int get finishedRounds => _finished;
  bool get isSolved => _solved;
  bool get isFinished => _finished >= totalRounds;
  bool get firstTry => _unfairTries == 0;

  /// Plates that do not hold a fair share. Only meaningful once the tray is
  /// empty: these are the plates that wobble.
  Set<int> get unequalPlates => {
    for (var i = 0; i < plateCount; i++)
      if (_plates[i] != share) i,
  };

  void _setUp(({int plates, int total})? previous) {
    final options = [
      for (final r in fairShareRounds(band))
        if (r != previous) r,
    ];
    final r = options[_random.nextInt(options.length)];
    _total = r.total;
    _plates = List.filled(r.plates, 0);
  }

  /// Moves a date from the tray onto plate [plate].
  ShareOutcome give(int plate) {
    if (_solved || isFinished) return ShareOutcome.ignored;
    RangeError.checkValidIndex(plate, _plates);
    // An empty tray: tapping a plate asks the question again.
    if (onTray == 0) return _check();
    _plates[plate]++;
    if (onTray == 0) return _check();
    return ShareOutcome.added;
  }

  /// Moves a date from plate [plate] back to the tray.
  ShareOutcome takeBack(int plate) {
    if (_solved || isFinished) return ShareOutcome.ignored;
    RangeError.checkValidIndex(plate, _plates);
    if (_plates[plate] == 0) return ShareOutcome.ignored;
    _plates[plate]--;
    return ShareOutcome.removed;
  }

  ShareOutcome _check() {
    if (unequalPlates.isEmpty) {
      _solved = true;
      _finished++;
      return ShareOutcome.fair;
    }
    _unfairTries++;
    return ShareOutcome.notFair;
  }

  /// Starts the next round. Call once the share is fair.
  void next() {
    assert(_solved, 'Share the dates fairly first.');
    if (isFinished) return;
    _roundIndex++;
    _solved = false;
    _unfairTries = 0;
    _setUp((plates: plateCount, total: _total));
  }
}
