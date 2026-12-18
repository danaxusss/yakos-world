import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/books/book_pack.dart';
import 'package:yakos_world/activities/books/book_reader_screen.dart';
import 'package:yakos_world/activities/books/book_shelf_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/parent/credits_screen.dart';
import 'package:yakos_world/profiles/age_band.dart';

Book loadBook(String id) => Book.fromJson(
  jsonDecode(File(Book.assetPathOf(id)).readAsStringSync())
      as Map<String, dynamic>,
);

BookShelf loadShelf() => BookShelf([
  for (final id in BookShelf.parseIds(
    File(BookShelf.assetPath).readAsStringSync(),
  ))
    loadBook(id),
]);

Map<String, dynamic> bookJson({List<String>? arPages}) => {
  'id': 'test',
  'review': 'pending native-speaker review',
  'licence': 'CC BY 4.0',
  'publisher': 'Pub',
  'cover': 'c.jpg',
  'pictures': ['a.jpg', 'b.jpg'],
  'languages': {
    'en': {
      'title': 'T',
      'author': 'A',
      'illustrator': 'I',
      'source': 'S',
      'pages': ['one', 'two'],
    },
    'ar': {
      'title': 'ت',
      'author': 'A',
      'illustrator': 'I',
      'translator': 'Tr',
      'source': 'S',
      'pages': arPages ?? ['وَاحِد', 'اِثْنَان'],
    },
  },
};

void main() {
  setUp(rootBundle.clear);

  group('book pack', () {
    test('parses languages and walks cover, pages and credits', () {
      final book = Book.fromJson(bookJson());
      expect(book.reviewed, isFalse);
      expect(book.isIn('fr'), isFalse);
      expect(book.texts['en']!.translator, isNull);
      expect(book.texts['ar']!.translator, 'Tr');
      final cursor = BookCursor(book);
      expect(cursor.pageCount, 3);
      expect(cursor.isCover, isTrue);
      expect(cursor.picture, 'c.jpg');
      expect(cursor.textIn('en'), 'T');
      expect(cursor.back(), isFalse);
      expect(cursor.next(), isTrue);
      expect(cursor.textIn('ar'), 'وَاحِد');
      expect(cursor.next(), isTrue);
      expect(cursor.isLastPage, isTrue);
      expect(cursor.picture, 'b.jpg');
      expect(cursor.next(), isFalse);
      cursor.restart();
      expect(cursor.index, 0);
    });

    test('every page needs a text in every language', () {
      expect(
        () => Book.fromJson(bookJson(arPages: ['وَاحِد'])),
        throwsFormatException,
      );
    });

    test('the shelf only shows books in the child\'s language', () {
      final shelf = BookShelf([Book.fromJson(bookJson())]);
      expect(shelf.booksIn('ar'), hasLength(1));
      expect(shelf.booksIn('fr'), isEmpty);
    });
  });

  group('bundled books', () {
    final shelf = loadShelf();
    final credits = Credit.parse(File(Credit.assetPath).readAsStringSync());
    final pubspec = File('pubspec.yaml').readAsStringSync();

    test('6 to 9 books, each in English, Arabic and French', () {
      expect(shelf.books.length, inInclusiveRange(6, 9));
      for (final lang in ['en', 'ar', 'fr']) {
        expect(shelf.booksIn(lang), hasLength(shelf.books.length));
      }
    });

    test('every book is credited, licensed openly and awaits review', () {
      final tashkeel = RegExp('[\u064B-\u0652]');
      for (final book in shelf.books) {
        expect(book.reviewed, isFalse, reason: book.id);
        expect(book.licence, matches(RegExp(r'^CC BY \d\.\d$')));
        for (final text in book.texts.values) {
          expect(text.author, isNotEmpty);
          expect(text.illustrator, isNotEmpty);
        }
        expect(book.texts['ar']!.translator, isNotNull);
        expect(book.texts['fr']!.translator, isNotNull);
        expect(book.texts['ar']!.pages.join(), contains(tashkeel));
        for (final asset in book.assets) {
          expect(File(asset).existsSync(), isTrue, reason: asset);
          expect(
            pubspec,
            contains('- ${asset.substring(0, asset.lastIndexOf('/') + 1)}\n'),
          );
          expect(credits.any((c) => c.covers(asset)), isTrue, reason: asset);
        }
        expect(credits.any((c) => c.covers(Book.assetPathOf(book.id))), isTrue);
      }
    });
  });

  Future<RecordingVoice> pump(
    WidgetTester tester,
    Widget home, {
    Locale locale = const Locale('en'),
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final profile = await db.addProfile(
      name: 'Y',
      ageBand: AgeBand.littleExplorers.name,
    );
    final voice = RecordingVoice();
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppServices(
        db: db,
        voice: voice,
        settings: AppSettings(db, profiles: [profile]),
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return voice;
  }

  testWidgets('the reader reads each page aloud and credits the book', (
    tester,
  ) async {
    final book = loadBook('i_like_to_read');
    final voice = await pump(tester, BookReaderScreen(book: book));
    final en = book.texts['en']!;
    expect(voice.said.last, en.title);

    for (final page in en.pages.take(en.pages.length - 1)) {
      await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
      await tester.pumpAndSettle();
      expect(voice.said.last, page);
    }
    expect(find.byKey(const ValueKey('bookCredits')), findsNothing);
    await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
    await tester.pump(const Duration(seconds: 3));
    expect(voice.said.last, startsWith(en.pages.last));
    expect(find.byKey(const ValueKey('bookCredits')), findsOneWidget);
    expect(find.textContaining(en.author), findsOneWidget);
    expect(find.byIcon(Icons.replay_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump(const Duration(seconds: 3));
    expect(voice.said.last, en.pages[en.pages.length - 2]);
  });

  testWidgets('Arabic books read right to left with the translator credited', (
    tester,
  ) async {
    final book = loadBook('fire');
    final voice = await pump(
      tester,
      BookReaderScreen(book: book),
      locale: const Locale('ar'),
    );
    final ar = book.texts['ar']!;
    expect(voice.said.last, ar.title);
    final context = tester.element(find.byKey(const ValueKey('bookText')));
    expect(Directionality.of(context), TextDirection.rtl);
    for (var i = 0; i < ar.pages.length; i++) {
      await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
      await tester.pump(const Duration(seconds: 3));
    }
    expect(find.textContaining(ar.translator!), findsOneWidget);
  });

  testWidgets('the shelf shows covers and opens a book', (tester) async {
    final shelf = loadShelf();
    final voice = await pump(
      tester,
      BookShelfScreen(shelf: shelf),
      locale: const Locale('fr'),
    );
    expect(voice.said.single, 'Choisis un livre !');
    final first = shelf.books.first;
    expect(find.text(first.texts['fr']!.title), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('book_${first.id}')));
    await tester.pumpAndSettle();
    expect(find.byType(BookReaderScreen), findsOneWidget);
    expect(voice.said.last, first.texts['fr']!.title);
  });
}
