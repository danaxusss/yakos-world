import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/counting/counting.dart';
import 'package:yakos_world/activities/feed_camel/feed_camel_screen.dart';
import 'package:yakos_world/activities/number_choice/beach_scenes.dart';
import 'package:yakos_world/activities/number_choice/number_game.dart';
import 'package:yakos_world/activities/number_choice/number_train.dart';
import 'package:yakos_world/activities/picture_choice/picture.dart';
import 'package:yakos_world/content/numerals.dart';

void main() {
  group('numerals', () {
    test('Western digits by default', () {
      expect(formatNumber(12), '12');
      expect(const NumberItem(7).glyph, '7');
      expect(const ClockTime(7).glyph, '3:30');
    });

    test('Eastern Arabic digits are one switch away', () {
      expect(formatNumber(1209, numerals: Numerals.eastern), '١٢٠٩');
      expect(formatDigits('3:30', numerals: Numerals.eastern), '٣:٣٠');
    });
  });

  group('shell rows', () {
    test('no lone shell under a full row', () {
      expect(shellRows(1), [1]);
      expect(shellRows(3), [3]);
      expect(shellRows(4), [2, 2]);
      expect(shellRows(5), [3, 2]);
      expect(shellRows(9), [5, 4]);
      expect(shellRows(10), [5, 5]);
      for (var n = 1; n <= 20; n++) {
        final rows = shellRows(n);
        expect(rows.fold(0, (a, b) => a + b), n, reason: '$n');
        expect(rows.first - rows.last, lessThanOrEqualTo(1), reason: '$n');
        expect(rows.first, lessThanOrEqualTo(5), reason: '$n');
      }
    });
  });

  group('Jamal\'s bowl', () {
    const bowl = Size(400, 200);

    test('dates keep one size as the bowl fills', () {
      final one = bowlDateSlot(0, 1, bowl);
      final ten = bowlDateSlot(9, 10, bowl);
      expect(one.width, closeTo(ten.width, 0.001));
      expect(one.width, greaterThan(50));
    });

    test('dates stay inside the bowl and never overlap', () {
      for (final count in [1, 5, 10, 15]) {
        final slots = [
          for (var i = 0; i < count; i++) bowlDateSlot(i, count, bowl),
        ];
        for (final s in slots) {
          expect((Offset.zero & bowl).contains(s.topLeft), isTrue);
          expect(s.right, lessThanOrEqualTo(bowl.width));
          expect(s.bottom, lessThanOrEqualTo(bowl.height));
        }
        for (var i = 0; i < count; i++) {
          for (var j = i + 1; j < count; j++) {
            final o = slots[i].intersect(slots[j]);
            expect(o.width <= 0.01 || o.height <= 0.01, isTrue);
          }
        }
      }
    });
  });

  test('a lone star is drawn as small as in the group it is compared to', () {
    const one = Picture(
      shape: PictureShape.star,
      color: PictureColor.red,
      count: 1,
      slots: 4,
    );
    expect(one.slots, 4);
    expect(
      const Picture(shape: PictureShape.star, color: PictureColor.red).slots,
      1,
    );
  });

  testWidgets('number train wagons are big and couple together on a phone', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 600,
            height: 100,
            child: NumberTrain(numbers: [1, 2, null]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Rect wagon(String number) => tester.getRect(
      find
          .ancestor(of: find.text(number), matching: find.byType(AspectRatio))
          .first,
    );
    // As tall as the space allows, in their own shape, buffer to buffer.
    expect(wagon('1').height, greaterThan(60));
    expect(wagon('?').width, closeTo(wagon('1').width, 0.5));
    expect(wagon('2').left, closeTo(wagon('1').right, 0.5));
  });
}
