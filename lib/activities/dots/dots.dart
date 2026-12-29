import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../profiles/age_band.dart';

/// Where dots go on a letter.
enum DotPlace { above, below }

/// A letter made by putting [dots] dots at [place] on a dotless shape.
class DottedLetter {
  const DottedLetter({
    required this.id,
    required this.glyph,
    required this.name,
    required this.dots,
    required this.place,
  });

  factory DottedLetter.fromJson(Map<String, dynamic> json) => DottedLetter(
    id: json['id'] as String,
    glyph: json['glyph'] as String,
    name: json['name'] as String,
    dots: json['dots'] as int,
    place: DotPlace.values.byName(json['place'] as String),
  );

  final String id;
  final String glyph;

  /// The letter's name with tashkeel, for the device voice.
  final String name;
  final int dots;
  final DotPlace place;

  @override
  String toString() => 'DottedLetter($id)';
}

/// A letter shape without its dots, and the letters it can become.
class DotShape {
  const DotShape({
    required this.base,
    required this.above,
    required this.below,
    required this.letters,
    this.start = false,
    this.easy = false,
  });

  factory DotShape.fromJson(Map<String, dynamic> json) {
    Point<double> point(String key) {
      final [x, y] = (json[key] as List).cast<num>();
      return Point(x / 1000, y / 1000);
    }

    return DotShape(
      base: json['base'] as String,
      above: point('above'),
      below: point('below'),
      start: json['start'] as bool? ?? false,
      easy: json['easy'] as bool? ?? false,
      letters: [
        for (final letter in json['letters'] as List)
          DottedLetter.fromJson(letter as Map<String, dynamic>),
      ],
    );
  }

  final String base;

  /// Middle of the dots, in font sizes from the glyph's origin on the
  /// baseline, y up.
  final Point<double> above;
  final Point<double> below;
  final List<DottedLetter> letters;

  /// Makes several letters: a game opens with one of these.
  final bool start;

  /// Shown to ages 3–4 too.
  final bool easy;

  Point<double> anchor(DotPlace place) =>
      place == DotPlace.above ? above : below;

  /// The letter that [dots] dots at [place] make, or null for none.
  DottedLetter? letterWith(int dots, DotPlace place) {
    for (final letter in letters) {
      if (letter.dots == dots && letter.place == place) return letter;
    }
    return null;
  }
}

/// The shapes of the dots game, from `assets/content/dots/<language>.json`.
class DotsPack {
  const DotsPack({
    required this.language,
    required this.rounds,
    required this.shapes,
  });

  factory DotsPack.fromJson(Map<String, dynamic> json) => DotsPack(
    language: json['language'] as String,
    rounds: json['rounds'] as int,
    shapes: [
      for (final shape in json['shapes'] as List)
        DotShape.fromJson(shape as Map<String, dynamic>),
    ],
  );

  static Future<DotsPack> load(String language, {AssetBundle? bundle}) async {
    final source = await (bundle ?? rootBundle).loadString(
      'assets/content/dots/$language.json',
    );
    return DotsPack.fromJson(jsonDecode(source) as Map<String, dynamic>);
  }

  final String language;
  final int rounds;
  final List<DotShape> shapes;

  String skillId(DottedLetter letter) => '$language.dots.${letter.id}';
}

enum DotsOutcome {
  /// The right dots at the right place: the letter is made.
  made,

  /// The dots make another letter: say which one.
  otherLetter,

  /// These dots make no letter here.
  noLetter,

  /// The round is already solved.
  ignored,
}

/// Game logic of the dots game: put one, two or three dots above or below a
/// dotless letter to make the letter Kiki asks for.
class DotsSession {
  DotsSession({
    required DotsPack pack,
    required this.band,
    int? totalRounds,
    Random? random,
  }) : rounds = _pick(
         pack,
         band,
         totalRounds ?? pack.rounds,
         random ?? Random(),
       );

  final AgeBand band;

  /// The shape and the letter to make, for every round.
  final List<(DotShape, DottedLetter)> rounds;

  int _index = 0;
  int _misses = 0;
  bool _solved = false;

  int get roundIndex => _index;
  DotShape get shape => rounds[_index].$1;
  DottedLetter get target => rounds[_index].$2;
  bool get isSolved => _solved;
  int get finishedRounds => _index + (_solved ? 1 : 0);
  bool get isFinished => finishedRounds >= rounds.length;
  bool get firstTry => _misses == 0;

  /// Ages 3–4 see the finished letter and only choose how many dots; the
  /// place is given.
  bool get guided =>
      band == AgeBand.littleExplorers || band == AgeBand.curiousMinds;

  /// Whether the finished letter is shown: always for ages 3–4, and as help
  /// after two misses.
  bool get showsModel => guided || _misses >= 2 || _solved;

  List<DotPlace> get places => guided ? [target.place] : DotPlace.values;

  /// Opens with all letters of one shape that makes several (ب ت ث), so the
  /// child sees that only the dots change; then other shapes, one letter
  /// each. No letter comes twice until all have been asked.
  static List<(DotShape, DottedLetter)> _pick(
    DotsPack pack,
    AgeBand band,
    int count,
    Random random,
  ) {
    final easyOnly =
        band == AgeBand.littleExplorers || band == AgeBand.curiousMinds;
    final shapes = [
      for (final shape in pack.shapes)
        if (shape.easy || !easyOnly) shape,
    ]..shuffle(random);
    final opening = shapes.firstWhere(
      (s) => s.start,
      orElse: () => shapes.first,
    );
    List<(DotShape, DottedLetter)> all(DotShape shape) =>
        [for (final letter in shape.letters) (shape, letter)]..shuffle(random);
    final others = [
      for (final shape in shapes)
        if (shape != opening) all(shape),
    ];
    final order = [
      ...all(opening),
      for (final letters in others) letters.first,
      for (final letters in others) ...letters.skip(1),
    ];
    return [for (var i = 0; i < count; i++) order[i % order.length]];
  }

  /// The letter the child just made by mistake, after
  /// [DotsOutcome.otherLetter].
  DottedLetter? madeInstead;

  DotsOutcome place(int dots, DotPlace place) {
    if (_solved) return DotsOutcome.ignored;
    if (dots == target.dots && place == target.place) {
      _solved = true;
      return DotsOutcome.made;
    }
    _misses++;
    madeInstead = shape.letterWith(dots, place);
    return madeInstead == null ? DotsOutcome.noLetter : DotsOutcome.otherLetter;
  }

  /// Starts the next round. Call once the letter is made.
  void next() {
    assert(_solved, 'Make the letter first.');
    if (isFinished) return;
    _index++;
    _misses = 0;
    _solved = false;
    madeInstead = null;
  }
}
