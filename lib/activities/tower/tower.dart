import 'dart:collection';
import 'dart:math';

import '../../profiles/age_band.dart';

/// How a round of "Stack the tower" is played.
enum TowerMode {
  /// Ages 3–6: move discs until the pegs look like the small picture.
  copy,

  /// Ages 6–8: move the whole tower to the star peg (Tower of Hanoi).
  classic,
}

enum TowerOutcome {
  /// The top disc of a peg is lifted, ready to move.
  lifted,

  /// The lifted disc is put back where it was.
  putBack,

  /// A disc moved to another peg.
  moved,

  /// A disc moved and the pegs now match the picture.
  solved,

  /// A big disc cannot go on a small one: the disc wobbles and stays.
  refused,

  /// Nothing to lift, or the round is solved.
  ignored,
}

/// Three pegs. Each peg lists its discs from the bottom up; a disc is its
/// size, 1 (smallest) to the number of discs.
typedef Pegs = List<List<int>>;

const int pegCount = 3;

/// The pegs where disc `i + 1` sits on peg `where[i]`, stacked big to small.
Pegs pegsFrom(List<int> where) => [
  for (var peg = 0; peg < pegCount; peg++)
    [
      for (var size = where.length; size >= 1; size--)
        if (where[size - 1] == peg) size,
    ],
];

/// The fewest moves from [from] to [to] (same discs), by a search of every
/// arrangement: at most 3^4 = 81 for four discs.
int fewestMoves(Pegs from, Pegs to) {
  String key(Pegs p) => p.map((s) => s.join(',')).join('|');
  final goal = key(to);
  final seen = {key(from)};
  final queue = Queue<(Pegs, int)>()..add((from, 0));
  while (queue.isNotEmpty) {
    final (pegs, depth) = queue.removeFirst();
    if (key(pegs) == goal) return depth;
    for (var a = 0; a < pegCount; a++) {
      if (pegs[a].isEmpty) continue;
      for (var b = 0; b < pegCount; b++) {
        if (a == b || !canPlace(pegs[a].last, pegs[b])) continue;
        final next = [
          for (final s in pegs) [...s],
        ];
        next[b].add(next[a].removeLast());
        if (seen.add(key(next))) queue.add((next, depth + 1));
      }
    }
  }
  throw StateError('No way from ${key(from)} to $goal.');
}

/// Whether [disc] may go on top of [peg]: only onto an empty peg or a
/// bigger disc.
bool canPlace(int disc, List<int> peg) => peg.isEmpty || peg.last > disc;

/// One round's set-up for [band] in round [round].
({TowerMode mode, int discs, int minMoves, int maxMoves}) towerRound(
  AgeBand band,
  int round,
) => switch (band) {
  AgeBand.littleExplorers || AgeBand.curiousMinds => (
    mode: TowerMode.copy,
    discs: round == 0 ? 2 : 3,
    minMoves: 1,
    maxMoves: round == 0 ? 2 : 3,
  ),
  AgeBand.youngLearners => (
    mode: TowerMode.copy,
    discs: 3,
    minMoves: 2,
    maxMoves: round < 2 ? 4 : 6,
  ),
  AgeBand.brightStars => (
    mode: TowerMode.classic,
    discs: round < 2 ? 3 : 4,
    minMoves: 0,
    maxMoves: 0,
  ),
};

/// Game logic of "Stack the tower": move discs between three pegs, one at
/// a time, never a big disc on a small one, until the pegs look like the
/// target. Younger children copy a small tower picture; the oldest move a
/// whole tower to the star peg (the classic Tower of Hanoi).
///
/// A disc moves by tapping its peg then another peg ([tapPeg]), or by
/// dragging it ([move]).
class TowerSession {
  TowerSession({required this.band, int? totalRounds, Random? random})
    : totalRounds = totalRounds ?? (band == AgeBand.brightStars ? 3 : 4),
      _random = random ?? Random() {
    assert(this.totalRounds > 0);
    _setUp();
  }

  final AgeBand band;
  final int totalRounds;
  final Random _random;

  late TowerMode _mode;
  late Pegs _pegs;
  late Pegs _target;
  late int _fewest;
  int? _lifted;
  int _roundIndex = 0;
  int _finished = 0;
  int _moves = 0;
  int _refusals = 0;
  bool _solved = false;

  TowerMode get mode => _mode;
  Pegs get pegs => [for (final p in _pegs) List.unmodifiable(p)];
  Pegs get target => [for (final p in _target) List.unmodifiable(p)];
  int get discCount => _pegs.fold(0, (n, p) => n + p.length);

  /// The peg whose top disc is lifted, if any.
  int? get lifted => _lifted;

  /// In [TowerMode.classic], the peg the tower must reach.
  int get starPeg => pegCount - 1;

  int get moves => _moves;
  int get fewest => _fewest;
  int get roundIndex => _roundIndex;
  int get finishedRounds => _finished;
  bool get isSolved => _solved;
  bool get isFinished => _finished >= totalRounds;

  /// Solved without a refused move.
  bool get firstTry => _refusals == 0;

  void _setUp() {
    final round = towerRound(band, _roundIndex);
    _mode = round.mode;
    if (_mode == TowerMode.classic) {
      _pegs = pegsFrom(List.filled(round.discs, 0));
      _target = pegsFrom(List.filled(round.discs, starPeg));
    } else {
      // Random arrangements until one is the right distance away.
      while (true) {
        List<int> random() => [
          for (var i = 0; i < round.discs; i++) _random.nextInt(pegCount),
        ];
        final start = pegsFrom(random());
        final goal = pegsFrom(random());
        final d = fewestMoves(start, goal);
        if (d >= round.minMoves && d <= round.maxMoves) {
          _pegs = start;
          _target = goal;
          break;
        }
      }
    }
    _fewest = fewestMoves(_pegs, _target);
    _lifted = null;
    _moves = 0;
    _refusals = 0;
    _solved = false;
  }

  /// Taps peg [peg]: lifts its top disc, or puts the lifted disc on it.
  TowerOutcome tapPeg(int peg) {
    RangeError.checkValueInInterval(peg, 0, pegCount - 1, 'peg');
    if (_solved) return TowerOutcome.ignored;
    final from = _lifted;
    if (from == null) {
      if (_pegs[peg].isEmpty) return TowerOutcome.ignored;
      _lifted = peg;
      return TowerOutcome.lifted;
    }
    if (from == peg) {
      _lifted = null;
      return TowerOutcome.putBack;
    }
    return move(from, peg);
  }

  /// Moves the top disc of [from] onto [to] (a drag, or the second tap).
  TowerOutcome move(int from, int to) {
    RangeError.checkValueInInterval(from, 0, pegCount - 1, 'from');
    RangeError.checkValueInInterval(to, 0, pegCount - 1, 'to');
    if (_solved || _pegs[from].isEmpty) return TowerOutcome.ignored;
    if (from == to) {
      _lifted = null;
      return TowerOutcome.putBack;
    }
    if (!canPlace(_pegs[from].last, _pegs[to])) {
      // The disc stays lifted so the child can choose another peg.
      _refusals++;
      _lifted = from;
      return TowerOutcome.refused;
    }
    _pegs[to].add(_pegs[from].removeLast());
    _lifted = null;
    _moves++;
    if (_matches()) {
      _solved = true;
      _finished++;
      return TowerOutcome.solved;
    }
    return TowerOutcome.moved;
  }

  bool _matches() {
    for (var i = 0; i < pegCount; i++) {
      if (_pegs[i].length != _target[i].length) return false;
      for (var j = 0; j < _pegs[i].length; j++) {
        if (_pegs[i][j] != _target[i][j]) return false;
      }
    }
    return true;
  }

  /// Starts the next round. Call once the round is solved.
  void next() {
    assert(_solved, 'Solve the round first.');
    if (isFinished) return;
    _roundIndex++;
    _setUp();
  }
}
