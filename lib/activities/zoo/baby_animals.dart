import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../tap_choice/tap_choice_session.dart' show TapOutcome;

/// What the child looks for: a baby's mother, or an animal's home.
enum PairKind { mother, home }

/// A baby and its mother, or an animal and its home.
class AnimalPair {
  const AnimalPair({
    required this.id,
    required this.kind,
    required this.from,
    required this.to,
    required this.definite,
    required this.answer,
  });

  factory AnimalPair.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final kind = PairKind.values.where((k) => k.name == json['kind']);
    final from = json['from'];
    final to = json['to'];
    final definite = json['the'];
    final answer = json['answer'];
    if (id is! String ||
        kind.isEmpty ||
        from is! String ||
        to is! String ||
        definite is! Map ||
        answer is! Map) {
      throw const FormatException(
        'A pair needs an id, a kind, two pictures, "the" and "answer".',
      );
    }
    return AnimalPair(
      id: id,
      kind: kind.first,
      from: from,
      to: to,
      definite: Map<String, String>.from(definite),
      answer: Map<String, String>.from(answer),
    );
  }

  final String id;
  final PairKind kind;

  /// The baby or the animal as an emoji, shown if [fromArt] is missing.
  final String from;

  /// The mother or the home as an emoji, shown if [toArt] is missing.
  final String to;

  /// Illustrated baby or animal (`assets/pictures/zoo_families/`).
  String? get fromArt => switch (kind) {
    PairKind.mother => _art(_mothers[id], 'baby'),
    PairKind.home => _art(_homes[id]?.$1, null),
  };

  /// Illustrated mother or home.
  String? get toArt => switch (kind) {
    PairKind.mother => _art(_mothers[id], 'mother'),
    PairKind.home => _art(_homes[id]?.$2, null),
  };

  static String? _art(String? name, String? suffix) => name == null
      ? null
      : 'assets/pictures/zoo_families/$name${suffix == null ? '' : '_$suffix'}.png';

  /// Baby id to the animal name used in the picture files.
  static const Map<String, String> _mothers = {
    'kitten': 'cat',
    'puppy': 'dog',
    'calf': 'cow',
    'foal': 'horse',
    'bunny': 'rabbit',
    'chick': 'hen',
    'cub': 'tiger',
    'little_monkey': 'monkey',
  };

  /// Animal id to its animal and home picture names.
  static const Map<String, (String, String)> _homes = {
    'bee': ('animal_bee', 'home_hive'),
    'bird': ('animal_bird', 'home_nest'),
    'fish': ('animal_fish', 'home_sea'),
    'rabbit': ('animal_rabbit', 'home_burrow'),
    'cow': ('animal_cow', 'home_farm'),
    'camel': ('animal_camel', 'home_desert'),
    'penguin': ('animal_penguin', 'home_ice'),
  };

  /// The baby or animal as said inside the instruction ("the kitten").
  final Map<String, String> definite;

  /// The word for [to] ("cat", "nest").
  final Map<String, String> answer;

  String the(String language) => definite[language] ?? definite['en'] ?? id;
  String answerWord(String language) => answer[language] ?? answer['en'] ?? id;
}

class BabyAnimalsPack {
  const BabyAnimalsPack({
    required this.id,
    required this.rounds,
    required this.pairs,
  });

  factory BabyAnimalsPack.fromJson(Map<String, dynamic> json) {
    final pairs = [
      for (final p in json['pairs'] as List)
        AnimalPair.fromJson(Map<String, dynamic>.from(p as Map)),
    ];
    if (pairs.map((p) => p.id).toSet().length != pairs.length) {
      throw const FormatException('Pair ids must be unique.');
    }
    for (final kind in PairKind.values) {
      final ofKind = pairs.where((p) => p.kind == kind).toList();
      if (ofKind.isNotEmpty && ofKind.length < 3) {
        throw FormatException('Need at least 3 "${kind.name}" pairs.');
      }
      if (ofKind.map((p) => p.to).toSet().length != ofKind.length) {
        throw FormatException('Two "${kind.name}" pairs share a picture.');
      }
    }
    if (pairs.isEmpty) throw const FormatException('No pairs.');
    return BabyAnimalsPack(
      id: json['id'] as String,
      rounds: json['rounds'] as int? ?? 5,
      pairs: pairs,
    );
  }

  static const String assetPath = 'assets/content/zoo/baby_animals.json';

  static Future<BabyAnimalsPack> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath);
    return BabyAnimalsPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final String id;
  final int rounds;
  final List<AnimalPair> pairs;

  /// The baby or animal's name, said after the instruction.
  String nameClip(String language, AnimalPair pair) =>
      'assets/audio/$language/animals/${pair.id}.mp3';

  /// The mother's or home's word.
  String answerClip(String language, AnimalPair pair) =>
      'assets/audio/$language/animals/${pair.id}_${pair.kind.name}.mp3';
}

/// One round: find [target]'s mother or home among [choices].
class PairRound {
  PairRound({required this.target, required this.choices})
    : assert(choices.contains(target));

  final AnimalPair target;

  /// Pairs whose [AnimalPair.to] picture is shown as a card.
  final List<AnimalPair> choices;
  int wrongTaps = 0;
  bool get firstTry => wrongTaps == 0;
}

/// Game logic of "Baby animals": rounds of the same kind of pairs, each
/// target used at most once per game.
class BabyAnimalsSession {
  BabyAnimalsSession({
    required List<AnimalPair> pairs,
    required this.totalRounds,
    this.errorless = false,
    this.choiceCount = 3,
    Random? random,
  }) : assert(totalRounds > 0),
       assert(choiceCount >= 2),
       _random = random ?? Random() {
    _queue = [...pairs]..shuffle(_random);
    _pairs = List.unmodifiable(pairs);
    _current = _makeRound();
  }

  final Random _random;
  final int totalRounds;

  /// Toddler mode: tapping another card names it instead of "try again".
  final bool errorless;
  final int choiceCount;
  late final List<AnimalPair> _pairs;
  late List<AnimalPair> _queue;
  late PairRound _current;
  int _finished = 0;
  bool _solved = false;

  PairRound get current => _current;
  int get finishedRounds => _finished;
  bool get isSolved => _solved;
  bool get isFinished => _finished >= totalRounds;

  TapOutcome tap(AnimalPair choice) {
    if (_solved || isFinished) return TapOutcome.ignored;
    if (choice.id == _current.target.id) {
      _solved = true;
      _finished++;
      return TapOutcome.correct;
    }
    _current.wrongTaps++;
    return errorless ? TapOutcome.explored : TapOutcome.tryAgain;
  }

  void next() {
    assert(_solved, 'Solve the current round first.');
    if (isFinished) return;
    _solved = false;
    _current = _makeRound();
  }

  PairRound _makeRound() {
    if (_queue.isEmpty) _queue = [..._pairs]..shuffle(_random);
    final target = _queue.removeLast();
    final others =
        _pairs.where((p) => p.kind == target.kind && p.id != target.id).toList()
          ..shuffle(_random);
    final choices = [target, ...others.take(choiceCount - 1)]..shuffle(_random);
    return PairRound(target: target, choices: choices);
  }
}
