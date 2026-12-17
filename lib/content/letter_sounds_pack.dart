import 'dart:convert';

import 'package:flutter/services.dart';

/// Anything a child can pick in the tap-choice template: a letter, a number,
/// a shape... [glyph] is what the balloon shows.
abstract interface class ChoiceItem {
  String get id;
  String get glyph;
}

/// One letter in a letter sounds content pack.
class LetterItem implements ChoiceItem {
  const LetterItem({
    required this.id,
    required this.glyph,
    required this.sound,
    required this.word,
  });

  factory LetterItem.fromJson(Map<String, dynamic> json) {
    return LetterItem(
      id: _requireString(json, 'id'),
      glyph: _requireString(json, 'glyph'),
      sound: _requireString(json, 'sound'),
      word: _requireString(json, 'word'),
    );
  }

  /// Stable id, unique within the pack (used for skills and audio clips).
  @override
  final String id;

  /// The letter as shown to the child.
  @override
  final String glyph;

  /// How the letter sounds, written for text-to-speech.
  final String sound;

  /// A word that starts with the sound.
  final String word;

  @override
  String toString() => 'LetterItem($id)';
}

/// A letter sounds activity for one language, loaded from
/// `assets/content/letter_sounds/<language>.json`.
class LetterSoundsPack {
  const LetterSoundsPack({
    required this.id,
    required this.template,
    required this.language,
    required this.status,
    required this.rounds,
    required this.items,
  });

  factory LetterSoundsPack.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List || rawItems.length < 2) {
      throw const FormatException('A pack needs at least 2 items.');
    }
    final items = [
      for (final item in rawItems)
        LetterItem.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    final ids = items.map((i) => i.id).toSet();
    if (ids.length != items.length) {
      throw const FormatException('Item ids must be unique.');
    }
    final rounds = json['rounds'];
    if (rounds is! int || rounds < 1) {
      throw const FormatException('"rounds" must be a positive integer.');
    }
    return LetterSoundsPack(
      id: _requireString(json, 'id'),
      template: _requireString(json, 'template'),
      language: _requireString(json, 'language'),
      status: _requireString(json, 'status'),
      rounds: rounds,
      items: items,
    );
  }

  static String assetPath(String language) =>
      'assets/content/letter_sounds/$language.json';

  static Future<LetterSoundsPack> load(
    String language, {
    AssetBundle? bundle,
  }) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath(language));
    return LetterSoundsPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final String id;
  final String template;
  final String language;

  /// `draft` until reviewed by a native-speaking teacher, then `reviewed`.
  final String status;

  /// Rounds in one play session.
  final int rounds;
  final List<LetterItem> items;

  /// Skill id used for progress, e.g. `en.letter_sound.s`.
  String skillId(LetterItem item) => '$language.letter_sound.${item.id}';

  String soundClip(LetterItem item) =>
      'assets/audio/$language/letter_sounds/${item.id}_sound.mp3';

  String wordClip(LetterItem item) =>
      'assets/audio/$language/letter_sounds/${item.id}_word.mp3';
}

String _requireString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Missing or empty "$key".');
  }
  return value;
}
