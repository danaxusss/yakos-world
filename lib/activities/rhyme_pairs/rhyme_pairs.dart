import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../profiles/age_band.dart';

/// One pictured word of a rhyming pair.
class RhymeWord {
  const RhymeWord({
    required this.word,
    required this.ending,
    required this.picture,
    required this.clip,
  });

  factory RhymeWord.fromJson(Map<String, dynamic> json) {
    String field(String key) {
      final value = json[key];
      if (value is! String || value.isEmpty) {
        throw FormatException('A rhyme word needs "$key".');
      }
      return value;
    }

    final word = field('word');
    final ending = field('ending');
    if (!word.endsWith(ending)) {
      throw FormatException('"$word" does not end in "$ending".');
    }
    return RhymeWord(
      word: word,
      ending: ending,
      picture: field('picture'),
      clip: field('clip'),
    );
  }

  final String word;

  /// The part that rhymes, coloured once the pair is found.
  final String ending;

  /// Asset path of the picture.
  final String picture;

  /// Recording of [word] inside `assets/audio/<language>/`, without `.mp3`.
  final String clip;

  String get start => word.substring(0, word.length - ending.length);
}

/// Two words that rhyme, like cat and hat.
class RhymePair {
  const RhymePair({required this.id, required this.words, this.near});

  factory RhymePair.fromJson(Map<String, dynamic> json) {
    final words = [
      for (final w in json['words'] as List)
        RhymeWord.fromJson(Map<String, dynamic>.from(w as Map)),
    ];
    if (words.length != 2) {
      throw const FormatException('A rhyming pair has exactly 2 words.');
    }
    return RhymePair(
      id: json['id'] as String,
      words: words,
      near: json['near'] as String?,
    );
  }

  /// The sound they share, e.g. `at`.
  final String id;
  final List<RhymeWord> words;

  /// Pairs of one group sound alike (sock, fox) and never share a board.
  final String? near;
}

/// The content of the game, `assets/content/rhyme_pairs/<language>.json`.
class RhymePairsPack {
  const RhymePairsPack({
    required this.id,
    required this.language,
    required this.review,
    required this.pairs,
  });

  factory RhymePairsPack.fromJson(Map<String, dynamic> json) {
    final pairs = [
      for (final p in json['pairs'] as List)
        RhymePair.fromJson(Map<String, dynamic>.from(p as Map)),
    ];
    if (pairs.map((p) => p.id).toSet().length != pairs.length) {
      throw const FormatException('Pair ids must be unique.');
    }
    final words = [for (final p in pairs) ...p.words.map((w) => w.word)];
    if (words.toSet().length != words.length) {
      throw const FormatException('A word belongs to one pair only.');
    }
    return RhymePairsPack(
      id: json['id'] as String,
      language: json['language'] as String,
      review: json['review'] as String?,
      pairs: pairs,
    );
  }

  static Future<RhymePairsPack> load({
    String language = 'en',
    AssetBundle? bundle,
  }) async {
    final text = await (bundle ?? rootBundle).loadString(
      'assets/content/rhyme_pairs/$language.json',
      cache: false,
    );
    return RhymePairsPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final String id;
  final String language;
  final String? review;
  final List<RhymePair> pairs;

  String clip(RhymeWord word) => 'assets/audio/$language/${word.clip}.mp3';
  String skillId(RhymePair pair) => '$language.$id.${pair.id}';
}

/// Pairs on the board in each round.
List<int> rhymeRoundsFor(AgeBand band) =>
    band == AgeBand.brightStars ? const [3, 4, 4] : const [2, 3, 3];

/// A picture card on the board.
class RhymeCard {
  const RhymeCard(this.pair, this.word);

  final RhymePair pair;
  final RhymeWord word;
}

enum RhymeOutcome {
  /// The first card of a try.
  picked,

  /// The picked card again: hear it once more.
  repeated,
  matched,

  /// No rhyme. The first card stays picked, so the child can try another.
  different,
  ignored,
}

/// The rules of Rhyme pairs, free of UI: tap two cards that rhyme until the
/// board is done. No pair comes back within a game.
class RhymePairsSession {
  RhymePairsSession({
    required List<RhymePair> pairs,
    required this.rounds,
    Random? random,
  }) : assert(rounds.isNotEmpty),
       _pairs = List.of(pairs),
       _random = random ?? Random() {
    _queue = [..._pairs]..shuffle(_random);
    _deal();
  }

  final List<RhymePair> _pairs;
  final Random _random;

  /// Pairs per round.
  final List<int> rounds;
  late List<RhymePair> _queue;
  int _round = 0;
  List<RhymeCard> _cards = const [];
  int? _picked;
  final Set<String> _matched = {};
  final Set<String> _missed = {};

  int get roundIndex => _round;
  List<RhymeCard> get cards => _cards;

  /// Index of the card waiting for its rhyme.
  int? get picked => _picked;
  bool isMatched(RhymeCard card) => _matched.contains(card.pair.id);
  bool get isRoundDone => _matched.length * 2 == _cards.length;
  int get finishedRounds => _round + (isRoundDone ? 1 : 0);
  bool get isFinished => finishedRounds == rounds.length;

  /// Whether [pair] was found without a wrong try, for progress.
  bool firstTry(RhymePair pair) => !_missed.contains(pair.id);

  RhymeOutcome tap(int index) {
    final card = _cards[index];
    if (isMatched(card)) return RhymeOutcome.ignored;
    final first = _picked;
    if (first == null) {
      _picked = index;
      return RhymeOutcome.picked;
    }
    if (first == index) return RhymeOutcome.repeated;
    final pair = _cards[first].pair;
    if (pair.id == card.pair.id) {
      _matched.add(pair.id);
      _picked = null;
      return RhymeOutcome.matched;
    }
    _missed.add(pair.id);
    return RhymeOutcome.different;
  }

  void next() {
    assert(isRoundDone && !isFinished, 'Finish the board first.');
    _round++;
    _deal();
  }

  void _deal() {
    final count = rounds[_round];
    var chosen = _take(count);
    if (chosen.length < count) {
      _queue = [..._pairs]..shuffle(_random);
      chosen = _take(count);
    }
    _queue.removeWhere(chosen.contains);
    _matched.clear();
    _missed.clear();
    _picked = null;
    _cards = [
      for (final pair in chosen)
        for (final word in pair.words) RhymeCard(pair, word),
    ]..shuffle(_random);
  }

  List<RhymePair> _take(int count) {
    final chosen = <RhymePair>[];
    for (final pair in _queue) {
      if (chosen.length == count) break;
      if (pair.near != null && chosen.any((c) => c.near == pair.near)) continue;
      chosen.add(pair);
    }
    return chosen;
  }
}
