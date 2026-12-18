import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/robot/robot_path.dart';

RobotLevel level(List<String> map, [List<String> program = const []]) =>
    RobotLevel.fromJson({'id': 'x', 'map': map, 'program': program});

RobotPack pack(String name) => RobotPack.fromJson(
  jsonDecode(File('assets/content/robot/$name.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  test('parses a text map', () {
    final l = level(['S#.', '..G']);
    expect(l.cols, 3);
    expect(l.rows, 2);
    expect(l.start, const Point(0, 0));
    expect(l.goal, const Point(2, 1));
    expect(l.rocks, {const Point(1, 0)});
    expect(l.shortestPath(), 3);
    expect(l.maxCards, 6);
  });

  test('rejects broken maps', () {
    expect(() => level(['S.', '.']), throwsFormatException);
    expect(() => level(['S..']), throwsFormatException);
    expect(() => level(['S?G']), throwsFormatException);
    expect(() => level(['S.G'], ['jump']), throwsFormatException);
  });

  test('a good row reaches the star', () {
    final run = runProgram(level(['S#.', '..G']), [
      RobotMove.down,
      RobotMove.right,
      RobotMove.right,
    ]);
    expect(run.reachedGoal, isTrue);
    expect(run.bumped, isFalse);
    expect(run.path.length, 4);
  });

  test('Bip stops at a rock or the edge', () {
    final l = level(['S#.', '..G']);
    final rock = runProgram(l, [RobotMove.right, RobotMove.down]);
    expect(rock.bumped, isTrue);
    expect(rock.path, [l.start]);
    final edge = runProgram(l, [RobotMove.down, RobotMove.down]);
    expect(edge.bumped, isTrue);
    expect(edge.path.length, 2);
  });

  test('a short row stops before the star without bumping', () {
    final run = runProgram(level(['S.G']), [RobotMove.right]);
    expect(run.reachedGoal, isFalse);
    expect(run.bumped, isFalse);
  });

  test('turning a card cycles through all directions', () {
    expect(RobotMove.up.next, RobotMove.right);
    expect(RobotMove.up.next.next.next.next, RobotMove.up);
  });

  test('a pack rejects a level with no way to the star', () {
    expect(
      () => RobotPack.fromJson({
        'id': 'p',
        'mode': 'plan',
        'levels': [
          {
            'id': 'a',
            'map': ['S#G'],
          },
        ],
      }),
      throwsFormatException,
    );
  });

  group('shipped packs', () {
    for (final name in ['drive', 'plan', 'fix', 'collect']) {
      test('$name loads, mode matches and levels grow', () {
        final p = pack(name);
        expect(p.mode.name, name);
        expect(p.levels, isNotEmpty);
        final lengths = [for (final l in p.levels) l.shortestPath()!];
        for (var i = 1; i < lengths.length; i++) {
          expect(lengths[i], greaterThanOrEqualTo(lengths[i - 1]));
        }
      });
    }

    test('every fix level is solved by turning one card', () {
      for (final l in pack('fix').levels) {
        var fixable = false;
        for (var i = 0; i < l.program.length; i++) {
          for (final m in RobotMove.values) {
            final row = List.of(l.program)..[i] = m;
            if (runProgram(l, row).reachedGoal) fixable = true;
          }
        }
        expect(fixable, isTrue, reason: l.id);
      }
    });
  });
}
