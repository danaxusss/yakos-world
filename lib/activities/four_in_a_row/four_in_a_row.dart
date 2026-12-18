import 'dart:math';

import '../../profiles/age_band.dart';
import '../tictactoe/tictactoe.dart' show Mark, MoveOutcome;

export '../tictactoe/tictactoe.dart' show Mark, MoveOutcome;

/// Board size: 6 columns and 5 rows.
const int fourColumns = 6;
const int fourRows = 5;

/// Discs in a row needed to win.
const int fourToWin = 4;

/// A board stored row by row; row 0 is the top. Cell = row * columns + col.
/// Column 0 sits on the start side (left in LTR, right in RTL).
typedef FourBoard = List<Mark?>;

FourBoard emptyFourBoard() => List<Mark?>.filled(fourColumns * fourRows, null);

/// The row a disc dropped in [column] lands on, or null if the column is full.
int? landingRow(FourBoard board, int column) {
  for (var row = fourRows - 1; row >= 0; row--) {
    if (board[row * fourColumns + column] == null) return row;
  }
  return null;
}

/// The columns that still have room.
List<int> openColumns(FourBoard board) => [
  for (var c = 0; c < fourColumns; c++)
    if (board[c] == null) c,
];

/// The cells of a line of four that [mark] owns on [board], or null.
List<int>? fourLine(FourBoard board, Mark mark) {
  const directions = [(0, 1), (1, 0), (1, 1), (1, -1)];
  for (var r = 0; r < fourRows; r++) {
    for (var c = 0; c < fourColumns; c++) {
      for (final (dr, dc) in directions) {
        final cells = <int>[];
        for (var k = 0; k < fourToWin; k++) {
          final rr = r + dr * k;
          final cc = c + dc * k;
          if (rr < 0 || rr >= fourRows || cc < 0 || cc >= fourColumns) break;
          if (board[rr * fourColumns + cc] != mark) break;
          cells.add(rr * fourColumns + cc);
        }
        if (cells.length == fourToWin) return cells;
      }
    }
  }
  return null;
}

/// A column where dropping a disc of [mark] makes four in a row, or null.
int? _winningColumn(FourBoard board, Mark mark) {
  for (final c in openColumns(board)) {
    final next = [...board]..[landingRow(board, c)! * fourColumns + c] = mark;
    if (fourLine(next, mark) != null) return c;
  }
  return null;
}

/// How often Yako plays a thought-out move instead of a random one. Kept
/// low so children win often.
double fourSmartChanceFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers || AgeBand.curiousMinds => 0,
  AgeBand.youngLearners => 0.35,
  AgeBand.brightStars => 0.7,
};

/// Picks Yako's column. Never a full column.
///
/// With chance [fourSmartChanceFor] Yako wins if it can, else blocks the
/// child's four. Otherwise it picks a random open column, leaning towards
/// the middle for the oldest band.
int chooseFourMove(FourBoard board, AgeBand band, Random random) {
  final open = openColumns(board);
  assert(open.isNotEmpty, 'The board is full.');
  if (random.nextDouble() < fourSmartChanceFor(band)) {
    final smart =
        _winningColumn(board, Mark.yako) ?? _winningColumn(board, Mark.child);
    if (smart != null) return smart;
    if (band == AgeBand.brightStars) {
      final middle = open.where((c) => c == 2 || c == 3).toList();
      if (middle.isNotEmpty && random.nextBool()) {
        return middle[random.nextInt(middle.length)];
      }
    }
  }
  return open[random.nextInt(open.length)];
}

/// Game logic of "Four in a row with Yako", free of UI. The child plays
/// first in every round.
class FourInARowSession {
  FourInARowSession({required this.band, this.totalRounds = 2, Random? random})
    : assert(totalRounds > 0),
      _random = random ?? Random();

  final AgeBand band;
  final int totalRounds;
  final Random _random;

  FourBoard _board = emptyFourBoard();
  Mark _turn = Mark.child;
  MoveOutcome? _result;
  List<int>? _line;
  int? _lastCell;
  int _finished = 0;
  int _childWins = 0;

  List<Mark?> get board => List.unmodifiable(_board);
  Mark get turn => _turn;
  MoveOutcome? get result => _result;

  /// The winning four, to highlight.
  List<int>? get line => _line;

  /// The cell of the last disc dropped, to animate.
  int? get lastCell => _lastCell;
  bool get isRoundOver => _result != null;
  bool get isYakoTurn => !isRoundOver && _turn == Mark.yako;
  int get finishedRounds => _finished;
  int get childWins => _childWins;
  bool get isFinished => _finished >= totalRounds;

  /// The child drops a disc in [column].
  MoveOutcome play(int column) {
    if (isRoundOver || _turn != Mark.child) return MoveOutcome.ignored;
    if (column < 0 || column >= fourColumns) return MoveOutcome.ignored;
    final row = landingRow(_board, column);
    if (row == null) return MoveOutcome.ignored;
    return _place(row * fourColumns + column, Mark.child);
  }

  /// Yako drops a disc. Returns the column and the outcome.
  ({int column, MoveOutcome outcome}) yakoPlay() {
    if (!isYakoTurn) return (column: -1, outcome: MoveOutcome.ignored);
    final column = chooseFourMove(_board, band, _random);
    final row = landingRow(_board, column)!;
    return (
      column: column,
      outcome: _place(row * fourColumns + column, Mark.yako),
    );
  }

  MoveOutcome _place(int cell, Mark mark) {
    _board[cell] = mark;
    _lastCell = cell;
    final line = fourLine(_board, mark);
    final MoveOutcome outcome;
    if (line != null) {
      _line = line;
      outcome = mark == Mark.child ? MoveOutcome.childWon : MoveOutcome.yakoWon;
      if (mark == Mark.child) _childWins++;
    } else if (openColumns(_board).isEmpty) {
      outcome = MoveOutcome.draw;
    } else {
      _turn = mark == Mark.child ? Mark.yako : Mark.child;
      return MoveOutcome.placed;
    }
    _result = outcome;
    _finished++;
    return outcome;
  }

  /// Starts a new board once this one is over.
  void next() {
    assert(isRoundOver, 'Finish the board first.');
    if (isFinished) return;
    _board = emptyFourBoard();
    _turn = Mark.child;
    _result = null;
    _line = null;
    _lastCell = null;
  }
}
