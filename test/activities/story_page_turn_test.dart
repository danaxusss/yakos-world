import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/story/story_screen.dart';

void main() {
  test('pages slide in following the reading direction', () {
    // English and French: the next page comes in from the right.
    expect(pageSlideFrom(forward: true, rtl: false), 1);
    expect(pageSlideFrom(forward: false, rtl: false), -1);
    // Arabic: the next page comes in from the left.
    expect(pageSlideFrom(forward: true, rtl: true), -1);
    expect(pageSlideFrom(forward: false, rtl: true), 1);
  });
}
