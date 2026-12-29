import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/characters/friends.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/rewards/celebration.dart';
import 'package:yakos_world/rewards/sticker_book.dart';
import 'package:yakos_world/rewards/sticker_book_screen.dart';
import 'package:yakos_world/rewards/stickers.dart';
import 'package:yakos_world/world/world.dart';

import '../widgets/app_test.dart' show pumpApp;

void main() {
  group('StickerBook', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('a first finish gives a new sticker, later ones add stars', () async {
      final book = await StickerBook.load(db, 1);
      expect(book.has('memory'), isFalse);
      expect(await book.add('memory'), isTrue);
      expect(await book.add('memory'), isFalse);
      final again = await StickerBook.load(db, 1);
      expect(again.count('memory'), 2);
      expect(again.stars('memory'), 2);
      expect(again.total, 1);
    });

    test('each child has their own book', () async {
      await (await StickerBook.load(db, 1)).add('memory');
      expect((await StickerBook.load(db, 2)).has('memory'), isFalse);
    });

    test('stars stop at the maximum', () async {
      final book = await StickerBook.load(db, 1);
      for (var i = 0; i < 9; i++) {
        await book.add('patterns');
      }
      expect(book.stars('patterns'), StickerBook.maxStars);
    });

    test('a damaged entry starts an empty book', () async {
      await db.writeSetting(StickerBook.keyFor(1), 'not json');
      expect((await StickerBook.load(db, 1)).total, 0);
    });
  });

  test('every activity has a sticker on its island', () {
    for (final island in worldIslands) {
      for (final activity in island.activities) {
        expect(activityById(activity.id), same(activity));
        expect(islandOfActivity(activity.id), same(island));
      }
    }
    expect(activityById('nope'), isNull);
  });

  testWidgets('the celebration closes by itself and on a tap', (tester) async {
    var closed = 0;
    Widget overlay() => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: CelebrationOverlay(
        activity: memoryMatch,
        friend: Friend.qonfod,
        isNew: true,
        stars: 1,
        onDone: () => closed++,
      ),
    );
    await tester.pumpWidget(overlay());
    expect(find.byType(StickerBadge), findsOneWidget);
    expect(find.byType(FriendView), findsOneWidget);
    await tester.pump();
    await tester.pump(
      CelebrationOverlay.duration + const Duration(milliseconds: 50),
    );
    await tester.pump();
    expect(closed, 1);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(overlay());
    // A tap right after the winning tap doesn't skip the party.
    await tester.tapAt(const Offset(20, 20));
    expect(closed, 1);
    await tester.pump(
      CelebrationOverlay.tapGuard + const Duration(milliseconds: 50),
    );
    await tester.tapAt(const Offset(20, 20));
    expect(closed, 2);
    await tester.pumpWidget(const SizedBox());
  });

  test('the sticker fits a phone held sideways', () {
    expect(CelebrationOverlay.stickerSize(800), 200);
    expect(CelebrationOverlay.stickerSize(390), lessThan(180));
    expect(CelebrationOverlay.stickerSize(100), 96);
  });

  testWidgets('the sticker book shows earned and waiting stickers', (
    tester,
  ) async {
    final (db, voice, settings) = await pumpApp(
      tester,
      // Tall enough to show the whole book.
      size: const Size(1400, 6000),
    );
    await (await StickerBook.load(
      db,
      settings.activeProfile!.id,
    )).add('memory');
    await tester.tap(find.bySemanticsLabel('My stickers'));
    await tester.pumpAndSettle();
    expect(find.byType(StickerBookScreen), findsOneWidget);
    expect(voice.said.last, contains('stickers'));
    final badges = tester
        .widgetList<StickerBadge>(find.byType(StickerBadge))
        .toList();
    expect(badges.where((b) => !b.locked).map((b) => b.activity.id), [
      'memory',
    ]);
    expect(badges.where((b) => b.locked), isNotEmpty);
  });
}
