import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

/// One arrow card. Directions are on the screen (up is up), so they do not
/// flip in right-to-left languages.
enum RobotMove {
  up(0, -1),
  down(0, 1),
  left(-1, 0),
  right(1, 0);

  const RobotMove(this.dx, this.dy);
  final int dx;
  final int dy;

  Point<int> from(Point<int> p) => Point(p.x + dx, p.y + dy);

  /// The arrow turned a quarter clockwise, used to fix a card by tapping it.
  RobotMove get next => switch (this) {
    up => right,
    right => down,
    down => left,
    left => up,
  };

  static RobotMove parse(String name) => values.firstWhere(
    (m) => m.name == name,
    orElse: () => throw FormatException('Unknown move "$name".'),
  );
}

/// How a robot activity is played.
enum RobotMode {
  /// Each arrow moves Bip at once.
  drive,

  /// Arrows are put in a row, then Bip runs them all.
  plan,

  /// A row is given with a mistake; tap arrows to fix it, then run.
  fix,

  /// Like plan, but Bip must pick up every star on the way.
  collect,
}

/// One grid puzzle, written as a small text map:
/// `S` start, `G` goal (a star), `*` a star to collect (instead of a goal),
/// `#` rock, `.` path.
class RobotLevel {
  RobotLevel({
    required this.id,
    required this.cols,
    required this.rows,
    required this.start,
    required this.goal,
    required this.rocks,
    this.stars = const {},
    this.program = const [],
  });

  factory RobotLevel.fromJson(Map<String, dynamic> json) {
    final map = [for (final r in json['map'] as List) r as String];
    if (map.isEmpty || map.any((r) => r.length != map.first.length)) {
      throw const FormatException('Map rows must all have the same length.');
    }
    Point<int>? start;
    Point<int>? goal;
    final rocks = <Point<int>>{};
    final stars = <Point<int>>{};
    for (var y = 0; y < map.length; y++) {
      for (var x = 0; x < map[y].length; x++) {
        final p = Point(x, y);
        switch (map[y][x]) {
          case 'S':
            if (start != null) throw const FormatException('Two starts.');
            start = p;
          case 'G':
            if (goal != null) throw const FormatException('Two goals.');
            goal = p;
          case '*':
            stars.add(p);
          case '#':
            rocks.add(p);
          case '.':
            break;
          default:
            throw FormatException('Unknown map cell "${map[y][x]}".');
        }
      }
    }
    if (start == null || (goal == null) == stars.isEmpty) {
      throw const FormatException(
        'A map needs one S, and one G or some stars (*).',
      );
    }
    if (stars.length > 8) {
      throw const FormatException('At most 8 stars.');
    }
    return RobotLevel(
      id: json['id'] as String,
      cols: map.first.length,
      rows: map.length,
      start: start,
      goal: goal,
      rocks: rocks,
      stars: stars,
      program: [
        for (final m in (json['program'] as List?) ?? const [])
          RobotMove.parse(m as String),
      ],
    );
  }

  final String id;
  final int cols;
  final int rows;
  final Point<int> start;

  /// The star to reach, or null when the level has [stars] to collect.
  final Point<int>? goal;
  final Set<Point<int>> rocks;

  /// Stars to collect (collect mode), in any order.
  final Set<Point<int>> stars;

  /// The given row of arrows (fix mode only).
  final List<RobotMove> program;

  /// Where Bip must go: the goal, or every star.
  Set<Point<int>> get targets => goal != null ? {goal!} : stars;

  bool isOpen(Point<int> p) =>
      p.x >= 0 && p.y >= 0 && p.x < cols && p.y < rows && !rocks.contains(p);

  /// Fewest moves to reach every target, or null if one can't be reached.
  int? shortestPath() {
    final targetList = targets.toList();
    final all = (1 << targetList.length) - 1;
    int maskAt(Point<int> p, int mask) {
      final i = targetList.indexOf(p);
      return i < 0 ? mask : mask | (1 << i);
    }

    final first = (start, maskAt(start, 0));
    if (first.$2 == all) return 0;
    final dist = {first: 0};
    final queue = Queue.of([first]);
    while (queue.isNotEmpty) {
      final state = queue.removeFirst();
      final (p, mask) = state;
      for (final m in RobotMove.values) {
        final n = m.from(p);
        if (!isOpen(n)) continue;
        final next = (n, maskAt(n, mask));
        if (dist.containsKey(next)) continue;
        dist[next] = dist[state]! + 1;
        if (next.$2 == all) return dist[next];
        queue.add(next);
      }
    }
    return null;
  }

  /// Most cards a child may place in plan mode: room for a detour or two.
  int get maxCards => (shortestPath() ?? 0) + 3;
}

/// What happened when Bip ran a row of arrows.
class RobotRun {
  const RobotRun({
    required this.path,
    required this.reachedGoal,
    required this.bumped,
  });

  /// Every cell Bip stood on, starting with the start cell.
  final List<Point<int>> path;

  /// Bip reached the goal, or picked up every star.
  final bool reachedGoal;

  /// Bip tried to walk into a rock or off the grid and stopped.
  final bool bumped;

  /// Stars Bip picked up during the first [steps] moves.
  Set<Point<int>> collected(RobotLevel level, [int? steps]) => {
    for (final p in path.take((steps ?? path.length - 1) + 1))
      if (level.stars.contains(p)) p,
  };
}

/// Runs [program] on [level]. Bip stops once every target is reached, or at
/// the first move that would hit a rock or leave the grid.
RobotRun runProgram(RobotLevel level, List<RobotMove> program) {
  var pos = level.start;
  final path = [pos];
  final left = {...level.targets}..remove(pos);
  for (final move in program) {
    final next = move.from(pos);
    if (!level.isOpen(next)) {
      return RobotRun(path: path, reachedGoal: false, bumped: true);
    }
    pos = next;
    path.add(pos);
    left.remove(pos);
    if (left.isEmpty) {
      return RobotRun(path: path, reachedGoal: true, bumped: false);
    }
  }
  return RobotRun(path: path, reachedGoal: false, bumped: false);
}

/// A pack of levels: `assets/content/robot/<name>.json`.
class RobotPack {
  const RobotPack({required this.id, required this.mode, required this.levels});

  factory RobotPack.fromJson(Map<String, dynamic> json) {
    final mode = RobotMode.values.byName(json['mode'] as String);
    final levels = [
      for (final l in json['levels'] as List)
        RobotLevel.fromJson(Map<String, dynamic>.from(l as Map)),
    ];
    for (final l in levels) {
      if (l.shortestPath() == null) {
        throw FormatException('Level ${l.id} has no way to the star.');
      }
      if ((mode == RobotMode.collect) != l.stars.isNotEmpty) {
        throw FormatException(
          'Level ${l.id}: stars (*) belong in collect packs only.',
        );
      }
      if (mode == RobotMode.fix &&
          (l.program.isEmpty || runProgram(l, l.program).reachedGoal)) {
        throw FormatException('Fix level ${l.id} needs a row with a mistake.');
      }
    }
    return RobotPack(id: json['id'] as String, mode: mode, levels: levels);
  }

  static Future<RobotPack> load(String name, {AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(
      'assets/content/robot/$name.json',
      cache: false,
    );
    return RobotPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final String id;
  final RobotMode mode;
  final List<RobotLevel> levels;
}
