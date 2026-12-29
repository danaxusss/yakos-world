import 'dart:convert';
import 'dart:io';

import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/art/colouring.dart';
import 'package:yakos_world/activities/art/colouring_screen.dart';
import 'package:yakos_world/activities/art/svg_path.dart';
import 'package:yakos_world/profiles/age_band.dart';

/// Records each path drawn, in order.
class _RecordingCanvas implements Canvas {
  final List<Path> paths = [];

  @override
  void drawPath(Path path, Paint paint) => paths.add(path);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

const red = Color(0xFFE03A3E);
const blue = Color(0xFF2F6FD0);

/// A tap that lands on [region], at any whole or half page unit.
Offset? pointFor(ColouringPage page, ColouringRegion region) {
  final box = region.path.getBounds();
  for (var y = box.top; y < box.bottom; y += 0.5) {
    for (var x = box.left; x < box.right; x += 0.5) {
      final p = Offset(x, y);
      if (region.path.contains(p) && page.regionAt(p) == region) return p;
    }
  }
  return null;
}

void main() {
  final pack = ColouringPack.fromJson(
    jsonDecode(File(ColouringPack.assetPath).readAsStringSync())
        as Map<String, dynamic>,
  );
  ColouringPage page(String id) => pack.pages.firstWhere((p) => p.id == id);

  test('the book has many pages, for every level', () {
    final ids = pack.pages.map((p) => p.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(ids.length, greaterThanOrEqualTo(35));
    for (final level in ColouringLevel.values) {
      expect(
        pack.pages.where((p) => p.level == level).length,
        greaterThanOrEqualTo(7),
        reason: level.name,
      );
    }
  });

  test('every part of every page can be tapped', () {
    for (final page in pack.pages) {
      final most = switch (page.level) {
        ColouringLevel.simple => 17,
        ColouringLevel.medium => 30,
        ColouringLevel.detailed => 90,
      };
      expect(page.regions.length, inInclusiveRange(3, most), reason: page.id);
      for (final region in page.regions) {
        expect(
          pointFor(page, region),
          isNotNull,
          reason: '${page.id} ${region.id}',
        );
      }
    }
  });

  test("a child's own level comes first", () {
    for (final band in AgeBand.values) {
      final pages = pack.pagesFor(band);
      expect(pages.first.level, ColouringLevel.forBand(band));
      expect(pages.toSet(), pack.pages.toSet());
    }
    expect(
      pack.pagesFor(AgeBand.brightStars).last.level,
      ColouringLevel.simple,
    );
  });

  test('a small page is done when all of it is filled', () {
    final house = page('house');
    final s = ColouringSession(house);
    expect(s.tap(const Offset(1, 1), red), isNull, reason: 'paper');
    expect(s.filledCount, 0);

    final first = house.regions.first;
    final point = pointFor(house, first)!;
    expect(s.tap(point, red), first);
    // Recolouring is fine and does not count twice.
    s.tap(point, blue);
    expect(s.fillOf(first.id), blue);
    expect(s.filledCount, 1);
    expect(s.isComplete, isFalse);

    for (final region in house.regions) {
      s.tap(pointFor(house, region)!, red);
    }
    expect(s.isComplete, isTrue);
    s.clear();
    expect(s.filledCount, 0);
  });

  test('a big scene is done before the last tiny part', () {
    final s = ColouringSession(page('castle'));
    expect(s.neededCount, lessThan(s.page.regions.length));
    expect(s.neededCount, greaterThan(10));
  });

  test('a tap that just misses a part still counts', () {
    final target = ColouringPage(
      id: 'dot',
      level: ColouringLevel.simple,
      ink: '',
      regions: const ['M40 40L50 40L50 50L40 50Z'],
    );
    expect(target.regionAt(const Offset(52, 45)), isNotNull);
    expect(target.regionAt(const Offset(56, 45)), isNull);
  });

  test('the ink is drawn once, over all the parts', () {
    for (final page in pack.pages) {
      final canvas = _RecordingCanvas();
      ColouringPainter(
        ColouringSession(page),
        spread: const AlwaysStoppedAnimation(1),
      ).paint(canvas, const Size(400, 400));
      expect(canvas.paths, [...page.regions.map((r) => r.path), page.ink]);
    }
  });

  test('traced paths keep their holes and refuse unknown commands', () {
    final ring = parseTracedPath(
      'M0 0L10 0L10 10L0 10ZM3 3C3 3 7 3 7 3L7 7L3 7Z',
    );
    expect(ring.contains(const Offset(1, 5)), isTrue);
    expect(ring.contains(const Offset(5, 5)), isFalse);
    expect(() => parseTracedPath('Q1 2 3 4'), throwsFormatException);
  });
}
