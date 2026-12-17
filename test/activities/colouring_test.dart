import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/art/colouring.dart';

const red = Color(0xFFE03A3E);
const blue = Color(0xFF2F6FD0);

/// A point inside [region] that no later region covers.
Offset? pointFor(ColouringPage page, ColouringRegion region) {
  for (var y = 0.5; y < ColouringPage.size; y += 1) {
    for (var x = 0.5; x < ColouringPage.size; x += 1) {
      final p = Offset(x, y);
      if (page.regionAt(p) == region) return p;
    }
  }
  return null;
}

void main() {
  test('every page has a few regions, each one reachable by a tap', () {
    final ids = colouringPages.map((p) => p.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(colouringPages.length, greaterThanOrEqualTo(5));
    for (final page in colouringPages) {
      expect(page.regions.length, inInclusiveRange(3, 6), reason: page.id);
      final regionIds = page.regions.map((r) => r.id).toSet();
      expect(regionIds.length, page.regions.length, reason: page.id);
      for (final region in page.regions) {
        expect(
          pointFor(page, region),
          isNotNull,
          reason: '${page.id} ${region.id}',
        );
      }
    }
  });

  test('tapping fills a region; the page is done when all are filled', () {
    final page = colouringPages.firstWhere((p) => p.id == 'house');
    final s = ColouringSession(page);
    expect(s.tap(const Offset(1, 99), red), isNull, reason: 'paper');
    expect(s.filledCount, 0);

    final door = page.regions.firstWhere((r) => r.id == 'door');
    expect(s.tap(const Offset(50, 80), red), door);
    expect(s.fillOf('door'), red);
    // Recolouring is fine and does not count twice.
    s.tap(const Offset(50, 80), blue);
    expect(s.fillOf('door'), blue);
    expect(s.filledCount, 1);
    expect(s.isComplete, isFalse);

    for (final region in page.regions) {
      s.tap(pointFor(page, region)!, red);
    }
    expect(s.isComplete, isTrue);
    s.clear();
    expect(s.filledCount, 0);
  });
}
