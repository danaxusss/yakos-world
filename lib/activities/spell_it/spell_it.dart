import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../profiles/age_band.dart';

/// A word to spell, with its picture and recording.
class SpellWord {
  const SpellWord({
    required this.word,
    required this.picture,
    required this.clip,
  });

  factory SpellWord.fromJson(Map<String, dynamic> json) {
    String field(String key) {
      final value = json[key];
      if (value is! String || value.isEmpty) {
        throw FormatException('Missing "$key".');
      }
      return value;
    }

    final word = field('word');
    if (!RegExp(r'^[a-z]{3,6}$').hasMatch(word)) {
      throw FormatException('"$word" must be 3 to 6 small letters.');
    }
    return SpellWord(
      word: word,
      picture: field('picture'),
      clip: field('clip'),
    );
  }

  final String word;

  /// Path under `assets/pictures/`, without the extension.
  final String picture;

  /// Path under `assets/audio/<language>/`, without the extension.
  final String clip;

  String get pictureAsset => 'assets/pictures/$picture.png';
  String clipAsset(String language) => 'assets/audio/$language/$clip.mp3';
}

/// The words of the spelling game: `assets/content/spell_it/<language>.json`.
class SpellPack {
  const SpellPack({required this.language, required this.words});

  factory SpellPack.fromJson(Map<String, dynamic> json) {
    final words = [
      for (final w in json['words'] as List)
        SpellWord.fromJson(Map<String, dynamic>.from(w as Map)),
    ];
    if (words.map((w) => w.word).toSet().length != words.length) {
      throw const FormatException('Words must be unique.');
    }
    return SpellPack(language: json['language'] as String, words: words);
  }

  static Future<SpellPack> load(String language, {AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(
      'assets/content/spell_it/$language.json',
      cache: false,
    );
    return SpellPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final String language;
  final List<SpellWord> words;

  String skillId(SpellWord word) => '$language.spell_it.${word.word}';
}

/// Shortest and longest word of round [round] (from 0): it starts easy and
/// grows, 3–4 letters for the younger children and 4–6 for the older ones.
({int min, int max}) spellLengthFor(AgeBand band, int round) =>
    band == AgeBand.brightStars
    ? (round < 2 ? (min: 4, max: 4) : (min: 5, max: 6))
    : (round < 3 ? (min: 3, max: 3) : (min: 4, max: 4));

/// Misses on one word before the next letter is shown faintly in its slot.
int spellMissesBeforeHint(AgeBand band) => band == AgeBand.brightStars ? 2 : 1;

enum SpellOutcome { placed, wordDone, notYet, ignored }

/// The rules of the spelling game, free of UI. The letters of the word wait
/// as shuffled [tiles]; each goes into a slot of the word.
class SpellSession {
  SpellSession({
    required List<SpellWord> words,
    required this.band,
    this.totalRounds = 5,
    Random? random,
  }) : _random = random ?? Random() {
    final pool = [...words]..shuffle(_random);
    for (var i = 0; i < totalRounds; i++) {
      final length = spellLengthFor(band, i);
      final at = pool.indexWhere(
        (w) => w.word.length >= length.min && w.word.length <= length.max,
      );
      if (at < 0) throw StateError('Not enough words for round ${i + 1}.');
      _words.add(pool.removeAt(at));
    }
    _deal();
  }

  final AgeBand band;
  final int totalRounds;
  final Random _random;
  final List<SpellWord> _words = [];

  int roundIndex = 0;
  int misses = 0;

  /// The shuffled letters.
  late List<String> tiles;

  /// For each slot of the word, the index in [tiles] of the letter in it.
  late List<int?> slots;

  SpellWord get current => _words[roundIndex];
  bool get isWordDone => !slots.contains(null);
  int get finishedRounds => roundIndex + (isWordDone ? 1 : 0);
  bool get isFinished => finishedRounds == totalRounds;
  bool get firstTry => misses == 0;
  bool isUsed(int tile) => slots.contains(tile);

  /// The first empty slot, or -1 when the word is done.
  int get nextSlot => slots.indexOf(null);

  /// The slot that shows its letter faintly as a hint, or null.
  int? get hintSlot =>
      !isWordDone && misses >= spellMissesBeforeHint(band) ? nextSlot : null;

  void _deal() {
    final word = current.word;
    misses = 0;
    slots = List.filled(word.length, null);
    tiles = word.split('')..shuffle(_random);
    // Never deal the word already spelled.
    while (tiles.join() == word) {
      tiles.shuffle(_random);
    }
  }

  /// Puts [tile] into [slot], or into the next empty slot when it is tapped.
  /// Any copy of a double letter fits either of its slots.
  SpellOutcome place(int tile, {int? slot}) {
    if (isWordDone || isUsed(tile)) return SpellOutcome.ignored;
    final target = slot ?? nextSlot;
    if (slots[target] != null) return SpellOutcome.ignored;
    if (tiles[tile] != current.word[target]) {
      misses++;
      return SpellOutcome.notYet;
    }
    slots[target] = tile;
    return isWordDone ? SpellOutcome.wordDone : SpellOutcome.placed;
  }

  void next() {
    if (!isWordDone || isFinished) return;
    roundIndex++;
    _deal();
  }
}
