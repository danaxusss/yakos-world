import 'dart:math';

import '../../profiles/age_band.dart';

/// Basket weights and block weights per age band. The game opens from age 4;
/// younger bands get the easiest numbers.
({int minTarget, int maxTarget, int maxBlock}) balanceRange(AgeBand band) =>
    switch (band) {
      AgeBand.littleExplorers ||
      AgeBand.curiousMinds ||
      AgeBand.youngLearners => (minTarget: 2, maxTarget: 6, maxBlock: 3),
      AgeBand.brightStars => (minTarget: 5, maxTarget: 15, maxBlock: 5),
    };

enum BalanceOutcome {
  /// A block went onto the pan; the scale is not level yet.
  placed,

  /// A block went back to the shelf.
  removed,

  /// The pan is now heavier than the basket: "Too heavy! Take one off."
  /// Never a failure: the beam just tilts.
  tooHeavy,

  /// Both sides weigh the same: the beam is level. The round is solved.
  balanced,

  /// The round is solved, or the move does not apply.
  ignored,
}

/// How far the beam tilts for a pan that is [difference] heavier (positive)
/// or lighter (negative) than the basket: 0 when level, otherwise between
/// 0.4 and 1 in the direction of the heavier side.
double beamTilt(int difference) {
  if (difference == 0) return 0;
  final size = 0.4 + 0.6 * min(difference.abs(), 5) / 5;
  return difference.sign * size;
}

/// Splits [total] into [parts] numbers from 1 to [maxPart], at random.
List<int> splitWeights(int total, int parts, int maxPart, Random random) {
  assert(parts >= 1 && total >= parts && total <= parts * maxPart);
  final out = <int>[];
  var left = total;
  for (var i = parts; i > 1; i--) {
    final low = max(1, left - maxPart * (i - 1));
    final high = min(maxPart, left - (i - 1));
    final part = low + random.nextInt(high - low + 1);
    out.add(part);
    left -= part;
  }
  out.add(left);
  return out;
}

/// Game logic of "Balance the scale" on Number Beach: one pan holds a basket
/// that weighs [target]; the child puts numbered weight blocks from the
/// shelf on the other pan until the beam is level.
///
/// Idea from GCompris "Balance the scales", written from scratch.
class BalanceSession {
  BalanceSession({required this.band, this.totalRounds = 5, Random? random})
    : assert(totalRounds > 0),
      _random = random ?? Random() {
    _newRound(null);
  }

  final AgeBand band;
  final int totalRounds;
  final Random _random;

  late int _target;
  late List<int> _shelf;
  late List<int> _solution;
  final List<int> _onPan = [];
  int _roundIndex = 0;
  int _finished = 0;
  int _tooHeavy = 0;
  bool _solved = false;

  /// The basket's weight.
  int get target => _target;

  /// The weights of the blocks of this round, in shelf order.
  List<int> get shelf => List.unmodifiable(_shelf);

  /// Shelf indices of blocks that make [target] (one known solution).
  List<int> get solution => List.unmodifiable(_solution);

  /// Shelf indices of the blocks on the pan, in the order they were put.
  List<int> get onPan => List.unmodifiable(_onPan);

  bool isOnPan(int index) => _onPan.contains(index);

  /// Weights on the pan, in the order they were put.
  List<int> get panWeights => [for (final i in _onPan) _shelf[i]];

  int get panTotal => _onPan.fold(0, (sum, i) => sum + _shelf[i]);

  /// Pan minus basket: positive when the pan is heavier.
  int get difference => panTotal - _target;

  /// -1 when the basket side is down, 1 when the pan side is down, 0 level.
  int get tiltSign => difference.sign;

  /// The tilt of the beam, see [beamTilt].
  double get tilt => beamTilt(difference);

  int get roundIndex => _roundIndex;
  int get finishedRounds => _finished;
  bool get isSolved => _solved;
  bool get isFinished => _finished >= totalRounds;

  /// Solved without ever making the pan too heavy.
  bool get firstTry => _tooHeavy == 0;

  void _newRound(int? previous) {
    final r = balanceRange(band);
    final options = [
      for (var n = r.minTarget; n <= r.maxTarget; n++)
        if (n != previous) n,
    ];
    _target = options[_random.nextInt(options.length)];
    // At least two blocks, so the child adds; more only when needed.
    final parts = max(2, (_target / r.maxBlock).ceil());
    final needed = splitWeights(_target, parts, r.maxBlock, _random);
    final extra = band == AgeBand.brightStars ? 3 : 2;
    final blocks = [
      for (final w in needed) (w, true),
      for (var i = 0; i < extra; i++) (1 + _random.nextInt(r.maxBlock), false),
    ]..shuffle(_random);
    _shelf = [for (final b in blocks) b.$1];
    _solution = [
      for (final (i, b) in blocks.indexed)
        if (b.$2) i,
    ];
    _onPan.clear();
    _tooHeavy = 0;
    _solved = false;
  }

  /// Puts shelf block [index] on the pan.
  BalanceOutcome place(int index) {
    if (_solved || isFinished) return BalanceOutcome.ignored;
    if (index < 0 || index >= _shelf.length || isOnPan(index)) {
      return BalanceOutcome.ignored;
    }
    _onPan.add(index);
    return _check(BalanceOutcome.placed);
  }

  /// Takes block [index] off the pan, back to the shelf.
  BalanceOutcome takeBack(int index) {
    if (_solved || isFinished || !isOnPan(index)) {
      return BalanceOutcome.ignored;
    }
    _onPan.remove(index);
    return _check(BalanceOutcome.removed);
  }

  BalanceOutcome _check(BalanceOutcome moved) {
    if (difference == 0) {
      _solved = true;
      _finished++;
      return BalanceOutcome.balanced;
    }
    if (difference > 0 && moved == BalanceOutcome.placed) {
      _tooHeavy++;
      return BalanceOutcome.tooHeavy;
    }
    return moved;
  }

  /// Starts the next round. Call once the scale is level.
  void next() {
    assert(_solved, 'Balance the scale first.');
    if (isFinished) return;
    _roundIndex++;
    _newRound(_target);
  }
}
