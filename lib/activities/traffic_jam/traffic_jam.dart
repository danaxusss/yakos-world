import 'dart:collection';
import 'dart:convert';

import 'package:flutter/services.dart';

/// Board size of a traffic jam puzzle: 6x6 cells.
const int jamSize = 6;

/// The row of the red car and of the exit (counted from the top).
const int jamExitRow = 2;

/// Id of the red car that has to leave the board.
const String redCarId = 'R';

/// A car (2 cells) or truck (3 cells) that slides along its own axis only.
class JamVehicle {
  const JamVehicle({
    required this.id,
    required this.horizontal,
    required this.length,
    required this.fixed,
  });

  /// One letter from the level picture; [redCarId] is the red car.
  final String id;
  final bool horizontal;
  final int length;

  /// The coordinate that never changes: the row of a horizontal vehicle,
  /// the column of a vertical one.
  final int fixed;

  bool get isRed => id == redCarId;
  bool get isTruck => length >= 3;
}

/// One slide: vehicle number [vehicle] moves so its first cell is at [to]
/// (a column for horizontal vehicles, a row for vertical ones).
typedef JamMove = ({int vehicle, int to});

/// A traffic jam puzzle, read from a 6-line picture: `R` is the red car,
/// other letters are cars and trucks, `.` is empty.
class JamLevel {
  JamLevel({
    required this.id,
    required this.vehicles,
    required this.start,
    required this.moves,
  });

  factory JamLevel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final rows = (json['board'] as List).cast<String>();
    if (rows.length != jamSize || rows.any((r) => r.length != jamSize)) {
      throw FormatException('Level $id: the board must be 6x6.');
    }
    final cells = <String, List<(int, int)>>{};
    for (var y = 0; y < jamSize; y++) {
      for (var x = 0; x < jamSize; x++) {
        final c = rows[y][x];
        if (c != '.') (cells[c] ??= []).add((x, y));
      }
    }
    if (!cells.containsKey(redCarId)) {
      throw FormatException('Level $id has no red car.');
    }
    final ids = [redCarId, ...cells.keys.where((k) => k != redCarId)];
    final vehicles = <JamVehicle>[];
    final start = <int>[];
    for (final c in ids) {
      final ps = cells[c]!;
      final xs = ps.map((p) => p.$1).toSet();
      final ys = ps.map((p) => p.$2).toSet();
      final horizontal = ys.length == 1;
      if (!horizontal && xs.length != 1) {
        throw FormatException('Level $id: "$c" is not straight.');
      }
      final along = (horizontal ? xs : ys).toList()..sort();
      final length = ps.length;
      if (length < 2 || length > 3 || along.last - along.first != length - 1) {
        throw FormatException('Level $id: "$c" must be 2 or 3 cells long.');
      }
      vehicles.add(
        JamVehicle(
          id: c,
          horizontal: horizontal,
          length: length,
          fixed: horizontal ? ys.single : xs.single,
        ),
      );
      start.add(along.first);
    }
    final red = vehicles.first;
    if (!red.horizontal || red.fixed != jamExitRow || red.length != 2) {
      throw FormatException('Level $id: the red car must lie on row 3.');
    }
    return JamLevel(
      id: id,
      vehicles: vehicles,
      start: List.unmodifiable(start),
      moves: json['moves'] as int? ?? 0,
    );
  }

  final String id;

  /// The red car is always first.
  final List<JamVehicle> vehicles;

  /// Starting position of each vehicle along its axis.
  final List<int> start;

  /// The fewest slides that solve it (written in the level file and
  /// checked by tests).
  final int moves;

  /// Which vehicle (index) covers each cell, row by row; -1 when empty.
  List<int> grid(List<int> state) {
    final g = List<int>.filled(jamSize * jamSize, -1);
    for (var i = 0; i < vehicles.length; i++) {
      for (final (x, y) in cellsOf(i, state[i])) {
        g[y * jamSize + x] = i;
      }
    }
    return g;
  }

  /// The cells vehicle [i] covers when its first cell is at [pos].
  Iterable<(int, int)> cellsOf(int i, int pos) sync* {
    final v = vehicles[i];
    for (var k = 0; k < v.length; k++) {
      yield v.horizontal ? (pos + k, v.fixed) : (v.fixed, pos + k);
    }
  }

  /// The lowest and highest position vehicle [i] can slide to in [state].
  ({int min, int max}) range(List<int> state, int i, [List<int>? grid]) {
    final g = grid ?? this.grid(state);
    final v = vehicles[i];
    bool free(int a) {
      if (a < 0 || a >= jamSize) return false;
      final cell = v.horizontal ? v.fixed * jamSize + a : a * jamSize + v.fixed;
      return g[cell] == -1;
    }

    var lo = state[i];
    while (free(lo - 1)) {
      lo--;
    }
    var hi = state[i];
    while (free(hi + v.length)) {
      hi++;
    }
    return (min: lo, max: hi);
  }

  /// True when the red car has reached the exit.
  bool isSolved(List<int> state) => state[0] == jamSize - vehicles[0].length;

  /// Every slide possible from [state].
  Iterable<JamMove> movesFrom(List<int> state) sync* {
    final g = grid(state);
    for (var i = 0; i < vehicles.length; i++) {
      final r = range(state, i, g);
      for (var to = r.min; to <= r.max; to++) {
        if (to != state[i]) yield (vehicle: i, to: to);
      }
    }
  }

  /// The shortest list of slides from [state] to the exit (breadth-first
  /// search; a 6x6 board has few enough positions). Null if there is none.
  List<JamMove>? solve(List<int> state) {
    String key(List<int> s) => s.join(',');
    final parents = <String, (String, JamMove)?>{key(state): null};
    final queue = Queue<List<int>>()..add(state);
    while (queue.isNotEmpty) {
      final s = queue.removeFirst();
      if (isSolved(s)) {
        final path = <JamMove>[];
        var k = key(s);
        for (var step = parents[k]; step != null; step = parents[k]) {
          path.add(step.$2);
          k = step.$1;
        }
        return path.reversed.toList();
      }
      final k = key(s);
      for (final move in movesFrom(s)) {
        final next = [...s]..[move.vehicle] = move.to;
        final nk = key(next);
        if (parents.containsKey(nk)) continue;
        parents[nk] = (k, move);
        queue.add(next);
      }
    }
    return null;
  }
}

/// The traffic jam levels, in the order they unlock.
class JamPack {
  JamPack(this.levels);

  factory JamPack.fromJson(Map<String, dynamic> json) => JamPack([
    for (final l in json['levels'] as List)
      JamLevel.fromJson(l as Map<String, dynamic>),
  ]);

  static Future<JamPack> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(
      'assets/content/traffic_jam/levels.json',
      cache: false,
    );
    return JamPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final List<JamLevel> levels;
}

/// Playing one level: slides, undo, restart and hints. No timer and no move
/// limit.
class JamSession {
  JamSession(this.level) : _state = [...level.start];

  final JamLevel level;
  List<int> _state;
  final List<List<int>> _undo = [];

  List<int> get state => List.unmodifiable(_state);
  int get moveCount => _undo.length;
  bool get canUndo => _undo.isNotEmpty;
  bool get isSolved => level.isSolved(_state);

  /// Where vehicle [i] may slide now.
  ({int min, int max}) range(int i) => level.range(_state, i);

  /// Slides vehicle [i] to [to]. Returns false (and changes nothing) when
  /// the slide is blocked, does not move, or the level is already solved.
  bool move(int i, int to) {
    if (isSolved || to == _state[i]) return false;
    final r = range(i);
    if (to < r.min || to > r.max) return false;
    _undo.add([..._state]);
    _state = [..._state]..[i] = to;
    return true;
  }

  /// Takes back the last slide.
  bool undo() {
    if (_undo.isEmpty) return false;
    _state = _undo.removeLast();
    return true;
  }

  /// Back to the starting picture.
  void restart() {
    _undo.clear();
    _state = [...level.start];
  }

  /// The next slide of a shortest solution from here, or null if solved.
  JamMove? hint() {
    if (isSolved) return null;
    final path = level.solve(_state);
    return (path == null || path.isEmpty) ? null : path.first;
  }
}

/// How many levels are open: the first, plus one for each solved level.
int unlockedAfter(int solvedIndex, int current, int total) {
  final next = solvedIndex + 2;
  final best = next > current ? next : current;
  return best > total ? total : best;
}
