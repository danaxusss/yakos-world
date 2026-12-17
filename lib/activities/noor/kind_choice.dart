import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

/// One of the two actions in a mini-story.
class KindOption {
  const KindOption({required this.picture, required this.words});

  factory KindOption.fromJson(Map<String, dynamic> json) => KindOption(
    picture: json['picture'] as String,
    words: Map<String, String>.from(json['words'] as Map),
  );

  final String picture;
  final Map<String, String> words;

  String word(String language) => words[language] ?? words['en'] ?? picture;
}

/// A short situation from a child's day, a kind action and another one.
class KindScenario {
  const KindScenario({
    required this.id,
    required this.yako,
    required this.prompt,
    required this.kind,
    required this.other,
  });

  factory KindScenario.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || json['kind'] is! Map || json['other'] is! Map) {
      throw const FormatException('A scenario needs an id and two options.');
    }
    return KindScenario(
      id: id,
      yako: json['yako'] as String,
      prompt: Map<String, String>.from(json['prompt'] as Map),
      kind: KindOption.fromJson(Map<String, dynamic>.from(json['kind'] as Map)),
      other: KindOption.fromJson(
        Map<String, dynamic>.from(json['other'] as Map),
      ),
    );
  }

  final String id;

  /// Yako's values picture shown after the kind choice, for example
  /// `values_sharing`.
  final String yako;
  final Map<String, String> prompt;
  final KindOption kind;
  final KindOption other;

  String promptText(String language) => prompt[language] ?? prompt['en']!;
  String get yakoAsset => 'assets/characters/yako/$yako.png';
}

class KindPack {
  const KindPack({required this.scenarios, required this.reviewed});

  factory KindPack.fromJson(Map<String, dynamic> json) {
    final scenarios = [
      for (final s in json['scenarios'] as List)
        KindScenario.fromJson(Map<String, dynamic>.from(s as Map)),
    ];
    if (scenarios.map((s) => s.id).toSet().length != scenarios.length) {
      throw const FormatException('Scenario ids must be unique.');
    }
    return KindPack(
      scenarios: scenarios,
      reviewed: json['review'] != 'pending',
    );
  }

  static const String assetPath = 'assets/content/noor/kind_choices.json';

  static Future<KindPack> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath);
    return KindPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final List<KindScenario> scenarios;
  final bool reviewed;

  String promptClip(String language, KindScenario s) =>
      'assets/audio/$language/kind/${s.id}.mp3';

  String optionClip(String language, KindScenario s, KindOption o) =>
      'assets/audio/$language/kind/${s.id}_${o.picture}.mp3';
}

enum KindOutcome {
  /// The kind action: Yako shows it and cheers.
  kind,

  /// The other action: "How would they feel?" and the child chooses again.
  /// Never a failure.
  thinkAgain,

  /// Toddler mode: the kind action is shown and named instead.
  shown,

  /// The story is already solved.
  ignored,
}

/// Choose the kind action: a few mini-stories in random order, the two
/// actions in random places.
class KindSession {
  KindSession({
    required List<KindScenario> scenarios,
    int rounds = 4,
    this.errorless = false,
    Random? random,
  }) : _random = random ?? Random() {
    stories = ([
      ...scenarios,
    ]..shuffle(_random)).take(min(rounds, scenarios.length)).toList();
    _arrange();
  }

  final bool errorless;
  final Random _random;
  late final List<KindScenario> stories;
  int _index = 0;
  bool _solved = false;
  late List<KindOption> options;

  KindScenario get current => stories[_index];
  int get index => _index;
  bool get isSolved => _solved;
  bool get isFinished => _solved && _index == stories.length - 1;

  void _arrange() {
    options = [current.kind, current.other]..shuffle(_random);
  }

  KindOutcome choose(KindOption option) {
    if (_solved) return KindOutcome.ignored;
    if (identical(option, current.kind)) {
      _solved = true;
      return KindOutcome.kind;
    }
    if (errorless) {
      _solved = true;
      return KindOutcome.shown;
    }
    return KindOutcome.thinkAgain;
  }

  /// Goes to the next story. Call once the story is solved.
  void next() {
    assert(_solved, 'Solve the story first.');
    if (isFinished) return;
    _index++;
    _solved = false;
    _arrange();
  }
}
