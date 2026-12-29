import 'dart:convert';

import 'package:flutter/services.dart';

/// One language of a picture book: its title, one short text per page and
/// the people who made it. Texts are copied verbatim from the source.
class BookText {
  const BookText({
    required this.title,
    required this.author,
    required this.illustrator,
    required this.pages,
    required this.source,
    this.translator,
  });

  factory BookText.fromJson(Map<String, dynamic> json) {
    final title = json['title'];
    final author = json['author'];
    final illustrator = json['illustrator'];
    final source = json['source'];
    if (title is! String || title.isEmpty) {
      throw const FormatException('A book needs a title.');
    }
    if (author is! String || illustrator is! String || source is! String) {
      throw FormatException('$title needs an author, illustrator and source.');
    }
    final translator = json['translator'];
    return BookText(
      title: title,
      author: author,
      illustrator: illustrator,
      source: source,
      translator: translator is String && translator.isNotEmpty
          ? translator
          : null,
      pages: [for (final p in json['pages'] as List? ?? const []) p as String],
    );
  }

  final String title;
  final String author;
  final String illustrator;

  /// Null for the book's original language.
  final String? translator;

  /// Where this language's text was copied from (shown as plain text).
  final String source;

  /// One text per picture.
  final List<String> pages;
}

/// An openly licensed picture book: a JSON pack in `assets/content/books/`
/// with its pictures in `assets/pictures/books/<id>/`.
class Book {
  const Book({
    required this.id,
    required this.cover,
    required this.pictures,
    required this.texts,
    required this.licence,
    required this.publisher,
    this.reviewed = true,
  });

  factory Book.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final cover = json['cover'];
    final licence = json['licence'];
    final publisher = json['publisher'];
    if (id is! String || cover is! String) {
      throw const FormatException('A book needs an id and a cover.');
    }
    if (licence is! String || publisher is! String) {
      throw FormatException('Book $id needs a licence and a publisher.');
    }
    final pictures = [
      for (final p in json['pictures'] as List? ?? const []) p as String,
    ];
    if (pictures.isEmpty) throw FormatException('Book $id has no pages.');
    final languages = json['languages'];
    final texts = <String, BookText>{
      if (languages is Map)
        for (final MapEntry(:key, :value) in languages.entries)
          key as String: BookText.fromJson(
            Map<String, dynamic>.from(value as Map),
          ),
    };
    if (texts.isEmpty) throw FormatException('Book $id has no language.');
    for (final MapEntry(:key, :value) in texts.entries) {
      if (value.pages.length != pictures.length) {
        throw FormatException('Book $id ($key): one text per picture.');
      }
    }
    final review = json['review'];
    return Book(
      id: id,
      cover: cover,
      pictures: pictures,
      texts: texts,
      licence: licence,
      publisher: publisher,
      reviewed: review is! String || !review.startsWith('pending'),
    );
  }

  static String assetPathOf(String id) => 'assets/content/books/$id.json';

  static Future<Book> load(String id, {AssetBundle? bundle}) =>
      (bundle ?? rootBundle)
          .loadString(assetPathOf(id))
          .then((t) => Book.fromJson(jsonDecode(t) as Map<String, dynamic>));

  final String id;

  /// Asset path of the cover picture.
  final String cover;

  /// Asset path of each page's picture, in reading order.
  final List<String> pictures;

  /// The book's text in each language it exists in, by language code.
  final Map<String, BookText> texts;

  /// For example `CC BY 3.0`.
  final String licence;
  final String publisher;

  /// False while the texts wait for a native-speaker review.
  final bool reviewed;

  bool isIn(String language) => texts.containsKey(language);

  /// Every picture the book shows.
  Set<String> get assets => {cover, ...pictures};
}

/// The shelf of picture books: `assets/content/books/shelf.json` lists the
/// packs in the order they stand on the shelf.
class BookShelf {
  const BookShelf(this.books);

  static const String assetPath = 'assets/content/books/shelf.json';

  static List<String> parseIds(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    return [for (final id in json['books'] as List) id as String];
  }

  static Future<BookShelf> load({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    final ids = parseIds(await b.loadString(assetPath));
    return BookShelf([for (final id in ids) await Book.load(id, bundle: b)]);
  }

  final List<Book> books;

  /// The books a child playing in [language] can read.
  List<Book> booksIn(String language) => [
    for (final book in books)
      if (book.isIn(language)) book,
  ];
}

/// Where the reader is in a book. Page 0 is the cover; pages 1 to
/// [pageCount] - 1 are the story pages, and the last one carries the credits.
class BookCursor {
  BookCursor(this.book);

  final Book book;
  int index = 0;

  int get pageCount => book.pictures.length + 1;
  bool get isCover => index == 0;
  bool get isFirstPage => index == 0;
  bool get isLastPage => index == pageCount - 1;

  /// The picture on the current page.
  String get picture => isCover ? book.cover : book.pictures[index - 1];

  /// The text on the current page in [language]: the title on the cover.
  String textIn(String language) {
    final text = book.texts[language]!;
    return isCover ? text.title : text.pages[index - 1];
  }

  /// The recording of the current page (0 is the title on the cover).
  String clipIn(String language) =>
      'assets/audio/$language/books/${book.id}_$index.mp3';

  bool next() {
    if (isLastPage) return false;
    index++;
    return true;
  }

  bool back() {
    if (isFirstPage) return false;
    index--;
    return true;
  }

  void restart() => index = 0;
}
