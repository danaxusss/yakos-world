import 'dart:math';

import '../../profiles/age_band.dart';

/// Rows and columns of the cover tiles: big tiles for toddlers, more and
/// smaller tiles for older children.
({int rows, int columns}) scratchGridFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => (rows: 3, columns: 4),
  AgeBand.curiousMinds => (rows: 4, columns: 5),
  AgeBand.youngLearners || AgeBand.brightStars => (rows: 5, columns: 6),
};

/// Share of tiles that must be rubbed away before the picture shows itself.
const double scratchRevealShare = 0.6;

enum ScratchOutcome {
  /// A tile came off.
  cleared,

  /// Enough is uncovered: the whole picture shows and says its name.
  revealed,

  /// The tile was already gone, or the round is over.
  ignored,
}

/// Game logic of "Scratch to reveal": coloured tiles hide a picture; rubbing
/// takes tiles away. Once most of it shows, the rest falls away and the
/// picture says its name. There is nothing to get wrong.
class ScratchSession {
  ScratchSession({
    required this.band,
    required List<String> pictures,
    this.totalRounds = 5,
    Random? random,
  }) : assert(totalRounds > 0),
       assert(pictures.isNotEmpty),
       _random = random ?? Random(),
       _pictures = List.of(pictures) {
    _pictures.shuffle(_random);
    _startRound();
  }

  final AgeBand band;
  final int totalRounds;
  final Random _random;
  final List<String> _pictures;
  late Set<int> _covered;
  int _roundIndex = 0;
  int _finished = 0;
  bool _revealed = false;

  int get rows => scratchGridFor(band).rows;
  int get columns => scratchGridFor(band).columns;
  int get tileCount => rows * columns;

  /// The hidden picture's id this round. Pictures do not repeat until every
  /// one was shown.
  String get picture => _pictures[_roundIndex % _pictures.length];

  int get roundIndex => _roundIndex;
  int get finishedRounds => _finished;
  bool get isRevealed => _revealed;
  bool get isFinished => _finished >= totalRounds;

  bool isCovered(int tile) => _covered.contains(tile);
  int get coveredCount => _covered.length;

  void _startRound() {
    _covered = {for (var i = 0; i < tileCount; i++) i};
    _revealed = false;
  }

  /// Rubs tile [tile] away.
  ScratchOutcome rub(int tile) {
    if (_revealed || isFinished) return ScratchOutcome.ignored;
    if (!_covered.remove(tile)) return ScratchOutcome.ignored;
    if (_covered.length <= tileCount * (1 - scratchRevealShare)) {
      _covered.clear();
      _revealed = true;
      _finished++;
      return ScratchOutcome.revealed;
    }
    return ScratchOutcome.cleared;
  }

  /// The tile under [x], [y] given as fractions 0..1 of the board, or null
  /// when outside it.
  int? tileAt(double x, double y) {
    if (x < 0 || y < 0 || x >= 1 || y >= 1) return null;
    return (y * rows).floor() * columns + (x * columns).floor();
  }

  /// Starts the next round once the picture was revealed.
  void next() {
    assert(_revealed, 'Reveal the picture first.');
    if (isFinished) return;
    if ((_roundIndex + 1) % _pictures.length == 0) {
      // Every picture was shown: shuffle again, never repeating the last one.
      final last = picture;
      do {
        _pictures.shuffle(_random);
      } while (_pictures.length > 1 && _pictures.first == last);
    }
    _roundIndex++;
    _startRound();
  }
}
