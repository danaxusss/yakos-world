import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../profiles/age_band.dart';

/// Letters that never join the letter after them.
const Set<String> _endsJoin = {
  'ا', 'أ', 'إ', 'آ', 'د', 'ذ', 'ر', 'ز', 'و', 'ؤ', 'ة', 'ى', 'ء', //
};

/// Joins letters visually without being a letter itself: ـ
const String tatweel = 'ـ';

bool _isMark(int rune) => (rune >= 0x064B && rune <= 0x0652) || rune == 0x0670;

/// The name of a letter and the clip that says it.
class LetterName {
  const LetterName({required this.say, required this.clip});

  final String say;
  final String clip;
}

/// A word to build and its picture.
class BuildWord {
  BuildWord({
    required this.id,
    required this.word,
    required this.picture,
    required this.clip,
  }) : parts = _split(word),
       assert(!word.contains(' '));

  factory BuildWord.fromJson(Map<String, dynamic> json) => BuildWord(
    id: json['id'] as String,
    word: json['word'] as String,
    picture: 'assets/pictures/${json['picture']}.png',
    clip: 'assets/audio/ar/${json['clip']}.mp3',
  );

  final String id;

  /// The word with its tashkeel, e.g. `بَاب`.
  final String word;
  final String picture;
  final String clip;

  /// Each letter with its marks, first letter first: `[بَ, ا, ب]`.
  final List<String> parts;

  int get length => parts.length;

  /// The bare letter at [index], without tashkeel.
  String letter(int index) => String.fromCharCode(parts[index].runes.first);

  bool _joinsNext(int index) =>
      index < length - 1 && !_endsJoin.contains(letter(index));

  /// The shape the letter at [index] takes in the word: `بـ`, `ـا`, `ب`.
  String shape(int index) => [
    if (index > 0 && _joinsNext(index - 1)) tatweel,
    letter(index),
    if (_joinsNext(index)) tatweel,
  ].join();

  /// The first [count] letters joined; a letter waiting for its neighbour
  /// reaches out to it.
  String built(int count) => [
    ...parts.take(count),
    if (count > 0 && _joinsNext(count - 1)) tatweel,
  ].join();

  static List<String> _split(String word) {
    final parts = <String>[];
    for (final rune in word.runes) {
      final char = String.fromCharCode(rune);
      if (_isMark(rune)) {
        parts.last += char;
      } else {
        parts.add(char);
      }
    }
    return parts;
  }
}

/// `assets/content/build_word/ar.json`.
class BuildWordPack {
  const BuildWordPack({required this.letters, required this.words});

  factory BuildWordPack.fromJson(Map<String, dynamic> json) => BuildWordPack(
    letters: {
      for (final MapEntry(:key, :value) in (json['letters'] as Map).entries)
        key as String: LetterName(
          say: value['say'] as String,
          clip: 'assets/audio/ar/${value['clip']}.mp3',
        ),
    },
    words: [
      for (final w in json['words'] as List)
        BuildWord.fromJson(Map<String, dynamic>.from(w as Map)),
    ],
  );

  static Future<BuildWordPack> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(
      'assets/content/build_word/ar.json',
      cache: false,
    );
    return BuildWordPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final Map<String, LetterName> letters;
  final List<BuildWord> words;
}

/// How the game plays for an age band.
class BuildWordLevel {
  const BuildWordLevel({
    required this.lengths,
    required this.guided,
    this.extraLetters = 0,
  });

  factory BuildWordLevel.of(AgeBand band) => band == AgeBand.brightStars
      ? const BuildWordLevel(
          lengths: [3, 4, 4, 5, 5],
          guided: false,
          extraLetters: 1,
        )
      : const BuildWordLevel(lengths: [3, 3, 3, 3, 4], guided: true);

  /// Letters in the word of each round.
  final List<int> lengths;

  /// Ages 4–6: the word shows faintly and the tiles already have the shape
  /// they take in it. Older children get plain letters that change shape as
  /// they join.
  final bool guided;

  /// Letters on the tray that are not in the word.
  final int extraLetters;
}

/// A letter on the tray.
class LetterTile {
  LetterTile(this.id, this.letter, this.label);

  final int id;
  final String letter;

  /// What the tile shows: the plain letter, or its shape in the word.
  String label;
  bool used = false;
}

enum PlaceOutcome { joined, finished, notThisOne, ignored }

/// Game logic of "Build the word": letters join one after the other, from
/// the right. A wrong letter just goes back to the tray.
class BuildWordSession {
  BuildWordSession({required this.pack, required this.level, Random? random})
    : _random = random ?? Random() {
    final pool = [...pack.words]..shuffle(_random);
    for (final length in level.lengths) {
      final word = pool.firstWhere((w) => w.length == length);
      pool.remove(word);
      words.add(word);
    }
    _setUp();
  }

  final BuildWordPack pack;
  final BuildWordLevel level;
  final Random _random;
  final List<BuildWord> words = [];

  int round = 0;

  /// Letters joined so far in this round.
  int placed = 0;
  int misses = 0;

  /// Misses on the letter that comes next.
  int _missesHere = 0;
  late List<LetterTile> tiles;

  BuildWord get word => words[round];
  bool get isBuilt => placed == word.length;
  bool get isFinished => round == words.length - 1 && isBuilt;
  int get finishedRounds => round + (isBuilt ? 1 : 0);

  /// The tile to nudge towards after two misses on the same letter.
  LetterTile? get hint {
    if (isBuilt || _missesHere < 2) return null;
    return tiles.firstWhere((t) => !t.used && t.letter == word.letter(placed));
  }

  void _setUp() {
    placed = 0;
    misses = 0;
    _missesHere = 0;
    final inWord = {for (var i = 0; i < word.length; i++) word.letter(i)};
    // أ and ا look alike and share a name, so never offer one for the other.
    final others = [
      for (final l in pack.letters.keys)
        if (!inWord.contains(l) && l != 'ا' && l != 'أ') l,
    ]..shuffle(_random);
    final labels = [
      for (var i = 0; i < word.length; i++)
        (word.letter(i), level.guided ? word.shape(i) : word.letter(i)),
      for (final l in others.take(level.extraLetters)) (l, l),
    ];
    // Never hand over the word already in order.
    final order = List.generate(labels.length, (i) => i);
    do {
      order.shuffle(_random);
    } while (_spellsWord(order));
    tiles = [for (final i in order) LetterTile(i, labels[i].$1, labels[i].$2)];
  }

  bool _spellsWord(List<int> order) {
    for (var i = 0; i < word.length; i++) {
      if (order[i] != i) return false;
    }
    return true;
  }

  PlaceOutcome place(LetterTile tile) {
    if (isBuilt || tile.used) return PlaceOutcome.ignored;
    if (tile.letter != word.letter(placed)) {
      misses++;
      _missesHere++;
      return PlaceOutcome.notThisOne;
    }
    // The same letter twice in a word (باب): either tile is right, and the
    // one left over takes the shape that is still needed.
    if (level.guided) {
      final shape = word.shape(placed);
      if (tile.label != shape) {
        final twin = tiles.firstWhere(
          (t) => !t.used && t.letter == tile.letter && t.label == shape,
        );
        twin.label = tile.label;
        tile.label = shape;
      }
    }
    tile.used = true;
    placed++;
    _missesHere = 0;
    return isBuilt ? PlaceOutcome.finished : PlaceOutcome.joined;
  }

  void next() {
    if (!isBuilt || isFinished) return;
    round++;
    _setUp();
  }
}
