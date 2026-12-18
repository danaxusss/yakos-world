import 'dart:convert';

import 'package:flutter/services.dart';

import '../../content/letter_sounds_pack.dart' show ChoiceItem;

/// One picture in a Noor Garden picture pack: a pillar of Islam, a Ramadan
/// tradition, something Allah created...
class NoorQuizItem implements ChoiceItem {
  const NoorQuizItem({
    required this.id,
    required this.picture,
    required this.name,
    required this.fact,
    this.question = const {},
    this.yako,
    this.display,
  });

  factory NoorQuizItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final fact = json['fact'];
    final question = json['question'];
    if (id is! String ||
        id.isEmpty ||
        name is! Map ||
        fact is! Map ||
        (question != null && question is! Map) ||
        (json['display'] != null && json['display'] is! String)) {
      throw const FormatException(
        'A picture needs an id, its name and what Yako says about it.',
      );
    }
    return NoorQuizItem(
      id: id,
      picture: (json['picture'] as String?) ?? id,
      name: Map<String, String>.from(name),
      fact: Map<String, String>.from(fact),
      question: question == null
          ? const {}
          : Map<String, String>.from(question as Map),
      yako: json['yako'] as String?,
      display: json['display'] as String?,
    );
  }

  @override
  final String id;

  /// Icon key used until the illustrator's picture arrives.
  final String picture;

  /// Yako's values picture (for example `values_ramadan_lantern`), shown
  /// instead of the icon when set.
  final String? yako;

  /// Arabic text shown big on the card instead of a picture, e.g. one of
  /// the beautiful names of Allah with its tashkeel.
  final String? display;

  /// The short label on the card.
  final Map<String, String> name;

  /// What Yako says once the picture is found or discovered.
  final Map<String, String> fact;

  /// "Which pillar is fasting in Ramadan?" Only quiz packs need it.
  final Map<String, String> question;

  @override
  String get glyph => id;

  String? get yakoAsset =>
      yako == null ? null : 'assets/characters/yako/$yako.png';

  String nameText(String language) => name[language] ?? name['en'] ?? id;
  String factText(String language) => fact[language] ?? fact['en'] ?? id;
  String questionText(String language) =>
      question[language] ?? question['en'] ?? nameText(language);
}

/// How a pack is played.
enum NoorQuizMode {
  /// Yako asks a question, the child taps the matching picture.
  quiz,

  /// Every picture is a surprise: tap each one to discover it. No wrong
  /// answers, so it suits toddlers.
  discover,
}

/// A Noor Garden picture pack, loaded from `assets/content/noor/<id>.json`.
/// Content only, so new packs need no new code. Every pack is reviewed by a
/// qualified teacher before release (`"review": "pending"` until then).
class NoorQuizPack {
  const NoorQuizPack({
    required this.id,
    required this.mode,
    required this.items,
    required this.reviewed,
    this.rounds = 4,
  });

  factory NoorQuizPack.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('A pack needs an id.');
    }
    final mode = NoorQuizMode.values
        .where((m) => m.name == (json['mode'] ?? 'quiz'))
        .firstOrNull;
    if (mode == null) {
      throw const FormatException('"mode" must be "quiz" or "discover".');
    }
    final items = [
      for (final i in json['items'] as List)
        NoorQuizItem.fromJson(Map<String, dynamic>.from(i as Map)),
    ];
    if (items.length < 2) {
      throw const FormatException('A pack needs at least two pictures.');
    }
    if (items.map((i) => i.id).toSet().length != items.length) {
      throw const FormatException('Item ids must be unique.');
    }
    if (mode == NoorQuizMode.quiz && items.any((i) => i.question.isEmpty)) {
      throw const FormatException('Every quiz picture needs a question.');
    }
    final rounds = json['rounds'] ?? 4;
    if (rounds is! int || rounds < 1) {
      throw const FormatException('"rounds" must be a positive integer.');
    }
    return NoorQuizPack(
      id: id,
      mode: mode,
      items: items,
      rounds: rounds,
      // "pending", "pending scholar review"...
      reviewed: !'${json['review'] ?? ''}'.startsWith('pending'),
    );
  }

  static Future<NoorQuizPack> load(
    String assetPath, {
    AssetBundle? bundle,
  }) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath);
    return NoorQuizPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final String id;
  final NoorQuizMode mode;
  final List<NoorQuizItem> items;
  final int rounds;
  final bool reviewed;

  String questionClip(String language, NoorQuizItem item) =>
      'assets/audio/$language/$id/${item.id}_question.mp3';

  String factClip(String language, NoorQuizItem item) =>
      'assets/audio/$language/$id/${item.id}.mp3';
}

/// The logic of the discover mode, free of UI: every tap discovers a
/// picture; the game ends when all of them are found. There is no wrong tap.
class DiscoverSession {
  DiscoverSession(List<NoorQuizItem> items) : items = List.unmodifiable(items);

  final List<NoorQuizItem> items;
  final Set<String> _found = {};

  int get foundCount => _found.length;
  bool get isFinished => _found.length == items.length;
  bool isFound(NoorQuizItem item) => _found.contains(item.id);

  /// Discovers [item]. Returns true the first time it is found; tapping it
  /// again only says its name again.
  bool tap(NoorQuizItem item) => _found.add(item.id);

  void reset() => _found.clear();
}
