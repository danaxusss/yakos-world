import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/widgets/screen_fit.dart';

void main() {
  group('fitCardGrid', () {
    test('a wide, short area puts all cards in one row', () {
      final grid = fitCardGrid(count: 4, area: const Size(800, 200));
      expect(grid.rows, 1);
      expect(grid.columns, 4);
      expect(grid.side, 188);
    });

    test('eight cards on a phone held sideways use two rows', () {
      final grid = fitCardGrid(count: 8, area: const Size(800, 200), gap: 12);
      expect(grid.rows, 2);
      expect(grid.columns, 4);
      expect(grid.side, 94);
    });

    test('a tall, narrow area stacks the cards', () {
      final grid = fitCardGrid(count: 4, area: const Size(360, 700));
      expect(grid.columns, 2);
      expect(grid.side, 172);
    });

    test('never larger than maxSide, and prefers fewer rows then', () {
      final grid = fitCardGrid(
        count: 3,
        area: const Size(1200, 700),
        maxSide: 170,
      );
      expect(grid.rows, 1);
      expect(grid.side, 170);
      expect(grid.width(20), 3 * 170 + 2 * 20);
    });

    test('every card fits inside the area', () {
      for (final count in [1, 2, 3, 5, 8, 12]) {
        for (final area in const [
          Size(812, 210),
          Size(360, 600),
          Size(1200, 500),
        ]) {
          final grid = fitCardGrid(count: count, area: area, gap: 10);
          expect(grid.columns * grid.rows, greaterThanOrEqualTo(count));
          expect(grid.width(10), lessThanOrEqualTo(area.width));
          expect(
            grid.rows * grid.side + (grid.rows - 1) * 10,
            lessThanOrEqualTo(area.height),
          );
        }
      }
    });
  });
}
