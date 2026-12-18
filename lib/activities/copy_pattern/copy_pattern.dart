import 'dart:math';

import '../../profiles/age_band.dart';

/// Colours used for patterns, easy to tell apart, in the order they are
/// added as children grow. Ids from `assets/content/colors/colors.json`.
const List<String> patternColors = ['red', 'yellow', 'blue', 'green', 'purple'];

/// The two ways to play the copy-a-pattern template.
enum PatternMode {
  /// "Copy the mosaic": the model stays in view beside the empty grid.
  mosaic,

  /// "Train from memory": a coloured train shows, drives off, and the child
  /// rebuilds it from memory. "Look again" brings it back any time.
  train,
}

/// Size of a pattern for an age band: rows, columns and how many colours.
({int rows, int columns, int colors}) patternSizeFor(
  PatternMode mode,
  AgeBand band,
) => switch ((mode, band)) {
  (PatternMode.mosaic, AgeBand.littleExplorers) => (
    rows: 1,
    columns: 2,
    colors: 2,
  ),
  (PatternMode.mosaic, AgeBand.curiousMinds) => (
    rows: 2,
    columns: 2,
    colors: 2,
  ),
  (PatternMode.mosaic, AgeBand.youngLearners) => (
    rows: 3,
    columns: 3,
    colors: 3,
  ),
  (PatternMode.mosaic, AgeBand.brightStars) => (rows: 4, columns: 4, colors: 4),
  (PatternMode.train, AgeBand.littleExplorers) => (
    rows: 1,
    columns: 2,
    colors: 2,
  ),
  (PatternMode.train, AgeBand.curiousMinds) => (rows: 1, columns: 3, colors: 3),
  (PatternMode.train, AgeBand.youngLearners) => (
    rows: 1,
    columns: 4,
    colors: 4,
  ),
  (PatternMode.train, AgeBand.brightStars) => (rows: 1, columns: 5, colors: 5),
};

enum PaintOutcome {
  /// The cell took the colour; more cells are empty.
  painted,

  /// Every cell is filled and matches the model.
  solved,

  /// Every cell is filled but some differ: those cells are emptied again
  /// for another go. Never a failure screen.
  tryAgain,

  /// Nothing happened (round solved, no colour chosen).
  ignored,
}

/// Game logic of the copy-a-pattern template, free of UI.
///
/// The child chooses a colour from the paint pots, then taps cells to paint
/// them. Once every cell is filled the copy is checked; cells that differ
/// are cleared and shown, so the child fixes only those.
class CopyPatternSession {
  CopyPatternSession({
    required this.mode,
    required this.band,
    this.totalRounds = 5,
    Random? random,
  }) : assert(totalRounds > 0),
       _random = random ?? Random() {
    _startRound();
  }

  final PatternMode mode;
  final AgeBand band;
  final int totalRounds;
  final Random _random;

  late List<String> _model;
  late List<String?> _copy;
  Set<int> _wrong = {};
  String? _selected;
  int _roundIndex = 0;
  int _finished = 0;
  int _retries = 0;
  bool _solved = false;

  int get rows => patternSizeFor(mode, band).rows;
  int get columns => patternSizeFor(mode, band).columns;
  int get cellCount => rows * columns;

  /// The paint pots this round, in a fixed order.
  List<String> get palette =>
      patternColors.take(patternSizeFor(mode, band).colors).toList();

  List<String> get model => List.unmodifiable(_model);
  List<String?> get copy => List.unmodifiable(_copy);

  /// Cells cleared by the last check, shown with a gentle wobble.
  Set<int> get wrongCells => Set.unmodifiable(_wrong);
  String? get selected => _selected;
  int get roundIndex => _roundIndex;
  int get finishedRounds => _finished;
  bool get isSolved => _solved;
  bool get isFinished => _finished >= totalRounds;
  bool get firstTry => _retries == 0;

  void _startRound() {
    final previous = _roundIndex == 0 ? null : _model;
    final colors = palette;
    do {
      _model = [
        for (var i = 0; i < cellCount; i++)
          colors[_random.nextInt(colors.length)],
      ];
      // Use at least two colours, so there is something to copy, and never
      // repeat the last pattern.
    } while (_model.toSet().length < 2 ||
        (previous != null && _listEquals(previous, _model)));
    _copy = List.filled(cellCount, null);
    _wrong = {};
    // Keep the paint pot in hand between rounds; start with the first.
    if (!colors.contains(_selected)) _selected = colors.first;
    _solved = false;
    _retries = 0;
  }

  /// Picks the paint pot [color].
  void select(String color) {
    assert(palette.contains(color), 'Unknown colour $color');
    _selected = color;
  }

  /// Paints [cell] with the chosen colour.
  PaintOutcome paint(int cell) {
    final color = _selected;
    if (_solved || isFinished || color == null) return PaintOutcome.ignored;
    _copy[cell] = color;
    _wrong.remove(cell);
    if (_copy.contains(null)) return PaintOutcome.painted;
    final wrong = {
      for (var i = 0; i < cellCount; i++)
        if (_copy[i] != _model[i]) i,
    };
    if (wrong.isEmpty) {
      _solved = true;
      _finished++;
      return PaintOutcome.solved;
    }
    _retries++;
    _wrong = wrong;
    for (final i in wrong) {
      _copy[i] = null;
    }
    return PaintOutcome.tryAgain;
  }

  /// Starts the next round once this one is solved.
  void next() {
    assert(_solved, 'Solve the pattern first.');
    if (isFinished) return;
    _roundIndex++;
    _startRound();
  }
}

bool _listEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
