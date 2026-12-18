import 'dart:math';

import '../../profiles/age_band.dart';

/// Who owns a square: the child (a star) or Yako (a moon).
enum Mark { child, yako }

/// The eight lines of three on a 3x3 board. Cells are numbered 0..8, row
/// by row, from the start side (left in LTR, right in RTL).
const List<List<int>> ticTacToeLines = [
  [0, 1, 2],
  [3, 4, 5],
  [6, 7, 8],
  [0, 3, 6],
  [1, 4, 7],
  [2, 5, 8],
  [0, 4, 8],
  [2, 4, 6],
];

const int _centre = 4;
const List<int> _corners = [0, 2, 6, 8];

/// The line of three that [mark] owns on [board], or null.
List<int>? winningLine(List<Mark?> board, Mark mark) {
  for (final line in ticTacToeLines) {
    if (line.every((i) => board[i] == mark)) return line;
  }
  return null;
}

/// The empty squares of [board].
List<int> emptyCells(List<Mark?> board) => [
  for (var i = 0; i < board.length; i++)
    if (board[i] == null) i,
];

/// A square that completes a line of three for [mark], or null.
int? _completing(List<Mark?> board, Mark mark) {
  for (final line in ticTacToeLines) {
    final mine = line.where((i) => board[i] == mark).length;
    final empty = line.where((i) => board[i] == null).toList();
    if (mine == 2 && empty.length == 1) return empty.single;
  }
  return null;
}

/// How often Yako plays a thought-out move instead of a random one.
double smartChanceFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers || AgeBand.curiousMinds => 0,
  AgeBand.youngLearners => 0.3,
  AgeBand.brightStars => 0.8,
};

/// Picks Yako's square on [board]. Never an occupied square.
///
/// With chance [smartChanceFor] Yako wins if it can, else blocks the child.
/// For the oldest band a thought-out move then prefers the centre, then a
/// corner. Otherwise Yako picks any empty square, so children can win.
int chooseYakoMove(List<Mark?> board, AgeBand band, Random random) {
  final empty = emptyCells(board);
  assert(empty.isNotEmpty, 'The board is full.');
  if (random.nextDouble() < smartChanceFor(band)) {
    final smart =
        _completing(board, Mark.yako) ?? _completing(board, Mark.child);
    if (smart != null) return smart;
    if (band == AgeBand.brightStars) {
      if (board[_centre] == null) return _centre;
      final corners = _corners.where((i) => board[i] == null).toList();
      if (corners.isNotEmpty) return corners[random.nextInt(corners.length)];
    }
  }
  return empty[random.nextInt(empty.length)];
}

/// What a move did to the board.
enum MoveOutcome {
  /// The mark is placed and the game goes on.
  placed,

  /// The child made three in a row.
  childWon,

  /// Yako made three in a row. Never a failure screen: "Good game!".
  yakoWon,

  /// The board is full with no line of three.
  draw,

  /// Nothing happened (not your turn, square taken, round over).
  ignored,
}

/// Game logic of "Play with Yako" (tic-tac-toe), free of UI.
///
/// The child always plays first. Each finished board is one round.
class TicTacToeSession {
  TicTacToeSession({required this.band, this.totalRounds = 3, Random? random})
    : assert(totalRounds > 0),
      _random = random ?? Random();

  final AgeBand band;
  final int totalRounds;
  final Random _random;

  List<Mark?> _board = List.filled(9, null);
  Mark _turn = Mark.child;
  MoveOutcome? _result;
  List<int>? _line;
  int _finished = 0;
  int _childWins = 0;

  List<Mark?> get board => List.unmodifiable(_board);
  Mark get turn => _turn;

  /// How the round ended, or null while it is played.
  MoveOutcome? get result => _result;

  /// The winning line of three, to highlight.
  List<int>? get line => _line;
  bool get isRoundOver => _result != null;
  bool get isYakoTurn => !isRoundOver && _turn == Mark.yako;
  int get finishedRounds => _finished;
  int get childWins => _childWins;
  bool get isFinished => _finished >= totalRounds;

  /// The child puts a star on [cell].
  MoveOutcome play(int cell) {
    if (isRoundOver || _turn != Mark.child || _board[cell] != null) {
      return MoveOutcome.ignored;
    }
    return _place(cell, Mark.child);
  }

  /// Yako puts a moon on a square of its choice. Returns the square and
  /// the outcome.
  ({int cell, MoveOutcome outcome}) yakoPlay() {
    if (!isYakoTurn) return (cell: -1, outcome: MoveOutcome.ignored);
    final cell = chooseYakoMove(_board, band, _random);
    return (cell: cell, outcome: _place(cell, Mark.yako));
  }

  MoveOutcome _place(int cell, Mark mark) {
    _board[cell] = mark;
    final line = winningLine(_board, mark);
    final MoveOutcome outcome;
    if (line != null) {
      _line = line;
      outcome = mark == Mark.child ? MoveOutcome.childWon : MoveOutcome.yakoWon;
      if (mark == Mark.child) _childWins++;
    } else if (!_board.contains(null)) {
      outcome = MoveOutcome.draw;
    } else {
      _turn = mark == Mark.child ? Mark.yako : Mark.child;
      return MoveOutcome.placed;
    }
    _result = outcome;
    _finished++;
    return outcome;
  }

  /// Starts a new board once this one is over. The child plays first.
  void next() {
    assert(isRoundOver, 'Finish the board first.');
    if (isFinished) return;
    _board = List.filled(9, null);
    _turn = Mark.child;
    _result = null;
    _line = null;
  }
}
