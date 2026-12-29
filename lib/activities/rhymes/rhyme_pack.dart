import 'dart:convert';

import 'package:flutter/services.dart';

/// One rhyme: a title, a picture from the app's own art and its lines.
class Rhyme {
  const Rhyme({
    required this.id,
    required this.title,
    required this.picture,
    required this.lines,
    this.source = '',
  });

  factory Rhyme.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final picture = json['picture'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('A rhyme needs an id.');
    }
    if (title is! String || title.trim().isEmpty) {
      throw FormatException('Rhyme $id needs a title.');
    }
    if (picture is! String || !picture.startsWith('assets/')) {
      throw FormatException('Rhyme $id needs a picture under assets/.');
    }
    final lines = [
      for (final line in json['lines'] as List? ?? const [])
        if (line is String && line.trim().isNotEmpty)
          line.trim()
        else
          throw FormatException('Rhyme $id has an empty line.'),
    ];
    if (lines.isEmpty) throw FormatException('Rhyme $id has no lines.');
    final source = json['source'];
    return Rhyme(
      id: id,
      title: title.trim(),
      picture: picture,
      lines: List.unmodifiable(lines),
      source: source is String ? source : '',
    );
  }

  final String id;

  /// Shown on the rhyme's card and said before the first line.
  final String title;

  /// Full asset path, for example `assets/pictures/zoo/cow.png`.
  final String picture;
  final List<String> lines;

  /// The recording of the title (0) or of line [n], counted from 1.
  String clip(String language, int n) =>
      'assets/audio/$language/rhymes/${id}_$n.mp3';

  /// Where the text comes from (for reviewers; not shown to children).
  final String source;
}

/// The rhymes of one language: `assets/content/rhymes/<language>.json`.
class RhymePack {
  const RhymePack({
    required this.language,
    required this.rhymes,
    this.reviewed = true,
  });

  factory RhymePack.fromJson(Map<String, dynamic> json) {
    final language = json['language'];
    if (language is! String || language.isEmpty) {
      throw const FormatException('A rhyme pack needs a language.');
    }
    final rhymes = [
      for (final r in json['rhymes'] as List? ?? const [])
        Rhyme.fromJson(Map<String, dynamic>.from(r as Map)),
    ];
    if (rhymes.isEmpty) throw const FormatException('A pack needs rhymes.');
    if (rhymes.map((r) => r.id).toSet().length != rhymes.length) {
      throw const FormatException('Rhyme ids must be unique.');
    }
    return RhymePack(
      language: language,
      rhymes: List.unmodifiable(rhymes),
      reviewed: !'${json['review'] ?? ''}'.startsWith('pending'),
    );
  }

  static String assetPathOf(String language) =>
      'assets/content/rhymes/$language.json';

  static Future<RhymePack> load(String language, {AssetBundle? bundle}) =>
      (bundle ?? rootBundle)
          .loadString(assetPathOf(language))
          .then(
            (t) => RhymePack.fromJson(jsonDecode(t) as Map<String, dynamic>),
          );

  final String language;
  final List<Rhyme> rhymes;

  /// False while the texts wait for a native-speaker review.
  final bool reviewed;
}

/// Where a read-along is: which line is lit and whether it reads on by
/// itself. Pure logic, so the screen only adds timers and voice.
class ReadAlong {
  ReadAlong(this.rhyme);

  final Rhyme rhyme;

  /// The lit line, or null before the first line and after the last.
  int? current;

  /// True while lines follow one another by themselves.
  bool playing = false;

  /// True once every line has been read at least once in order.
  bool finished = false;

  int get lineCount => rhyme.lines.length;

  /// Starts reading from the first line.
  void start() {
    current = 0;
    playing = true;
    finished = false;
  }

  /// Moves to the next line. Returns false (and stops) after the last one.
  bool next() {
    final at = current;
    if (!playing || at == null) return false;
    if (at + 1 >= lineCount) {
      playing = false;
      finished = true;
      current = null;
      return false;
    }
    current = at + 1;
    return true;
  }

  /// The child tapped a line: light it and read only that line again.
  void tapLine(int index) {
    if (index < 0 || index >= lineCount) return;
    playing = false;
    current = index;
  }

  /// How long to leave a line lit: the device voice reads slowly for young
  /// children, so about half a second per word plus a breath.
  static Duration lineDuration(String line) {
    final words = line.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final ms = 1400 + 480 * words.length + 25 * line.length;
    return Duration(milliseconds: ms.clamp(1800, 9000));
  }
}
