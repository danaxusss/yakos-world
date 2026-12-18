import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/tap_choice/tap_choice_game.dart';
import 'package:yakos_world/content/letter_sounds_pack.dart';

const _items = [
  LetterItem(id: 'a', glyph: 'a', sound: 'a', word: 'apple'),
  LetterItem(id: 'b', glyph: 'b', sound: 'b', word: 'ball'),
];

Future<TapChoiceGame<LetterItem>> _game(List<LetterItem> tapped) async {
  final game = TapChoiceGame<LetterItem>(
    onChoiceTapped: tapped.add,
    fontFamily: 'Andika',
    textDirection: TextDirection.ltr,
    semanticLabel: (item) => item.word,
  );
  game.onGameResize(Vector2(800, 400));
  // ignore: invalid_use_of_internal_member
  game.mount();
  game.showChoices(_items);
  // Let the balloons load and mount.
  await game.ready();
  return game;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each balloon has a screen-reader slot that taps it', () async {
    final tapped = <LetterItem>[];
    final game = await _game(tapped);
    expect(game.slots.value.map((s) => s.label), ['apple', 'ball']);
    expect(game.slots.value.first.rect.width, greaterThanOrEqualTo(120));
    game.tapChoice('b');
    expect(tapped.map((i) => i.id), ['b']);
  });

  test('a popped balloon puffs up, bursts and is gone', () async {
    final game = await _game([]);
    final balloon = game.children.whereType<ChoiceBalloon>().first;
    game.celebrate(_items.first);
    expect(balloon.isPopping, isTrue);
    // Its slot goes at once, so a screen reader can't tap it again.
    await Future<void>.delayed(Duration.zero);
    expect(game.slots.value.map((s) => s.id), ['b']);

    game.update(ChoiceBalloon.inflateTime * 0.8);
    expect(balloon.scale.x, greaterThan(1.15));

    game.update(ChoiceBalloon.inflateTime);
    game.update(0);
    expect(balloon.isMounted, isFalse);
    expect(game.children.whereType<PopBurst>(), hasLength(1));

    game.update(PopBurst.duration + 0.1);
    game.update(0);
    expect(game.children.whereType<PopBurst>(), isEmpty);
  });

  test(
    'a rebuild of the screen does not bring a popped balloon back',
    () async {
      final game = await _game([]);
      final balloon = game.children.whereType<ChoiceBalloon>().first;
      game.celebrate(_items.first);
      // GameWidget calls this on every rebuild, with the same size.
      game.onGameResize(Vector2(800, 400));
      game.update(0);
      expect(balloon.isMounted, isTrue);
      expect(balloon.isPopping, isTrue);
      expect(game.children.whereType<ChoiceBalloon>(), hasLength(2));
      // A real new size lays the round out again.
      game.onGameResize(Vector2(600, 400));
      await game.ready();
      expect(
        game.children.whereType<ChoiceBalloon>().where((b) => !b.isPopping),
        hasLength(2),
      );
    },
  );

  test('a wobble squashes and turns, then settles', () async {
    final game = await _game([]);
    final balloon = game.children.whereType<ChoiceBalloon>().first;
    game.wobble(_items.first);
    game.update(ChoiceBalloon.wobbleTime * 0.4);
    expect(balloon.angle, isNot(0));
    expect(balloon.scale.y, lessThan(1));
    game.update(ChoiceBalloon.wobbleTime);
    expect(balloon.angle, 0);
    expect(balloon.scale.x, 1);
    expect(balloon.isMounted, isTrue);
  });

  test('ink bounds come from the opaque pixels', () {
    const w = 10, h = 8;
    final rgba = Uint8List(w * h * 4);
    void dot(int x, int y) => rgba[(y * w + x) * 4 + 3] = 255;
    expect(inkBounds(rgba, w, h), isNull);
    dot(2, 1);
    dot(6, 5);
    expect(inkBounds(rgba, w, h), const Rect.fromLTRB(2, 1, 7, 6));
  });

  test('a high glyph is moved down onto the middle and shrunk to fit', () {
    // Ink in the top half of a 100 x 120 line box, like a letter with a
    // haraka sitting high.
    final placed = placeInk(
      ink: const Rect.fromLTWH(20, 0, 60, 60),
      box: const Size(100, 120),
      radius: 50,
    );
    // The ink is no bigger than its share of the balloon...
    final most = 100 * ChoiceBalloon.inkShare;
    expect(60 * placed.scale, closeTo(most, 0.001));
    // ...and its centre lands on the balloon's centre.
    final inkCentre =
        placed.centre +
        (const Offset(50, 30) - const Offset(50, 60)) * placed.scale;
    expect(inkCentre.dx, closeTo(50, 0.001));
    expect(inkCentre.dy, closeTo(50, 0.001));
  });

  test('small ink is centred but never blown up', () {
    final placed = placeInk(
      ink: const Rect.fromLTWH(40, 50, 20, 20),
      box: const Size(100, 100),
      radius: 60,
    );
    expect(placed.scale, 1);
    // The ink's centre (50, 60) is 10 below the box's: moved up by 10.
    expect(placed.centre, const Offset(60, 50));
  });
}
