import 'dart:convert';

import 'package:flutter/services.dart';

/// Anything a child can pick in the tap-choice template: a letter, a number,
/// a shape... [glyph] is what the balloon shows.
abstract interface class ChoiceItem {
  String get id;
  String get glyph;
}

/// A choice shown as a picture (an image asset) instead of a glyph.
abstract interface class PictureChoiceItem implements ChoiceItem {
  /// Asset path of the picture.
  String get pictureAsset;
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

/// A "hear it, tap it" pack for one language, loaded from
/// `assets/content/<activity>/<language>.json`: letter sounds, harakat,
/// syllables, words to blend... Each item has a glyph to show, a sound to say
/// and an example word.
class LetterSoundsPack {
  const LetterSoundsPack({
    required this.id,
    required this.template,
    required this.language,
    required this.status,
    this.review = '',
    this.skill = 'letter_sound',
    this.rotateSets = false,
    required this.rounds,
    required this.items,
    this._sets,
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
    final sets = _parseSets(json['sets'], items);
    return LetterSoundsPack(
      id: _requireString(json, 'id'),
      template: _requireString(json, 'template'),
      language: _requireString(json, 'language'),
      status: _requireString(json, 'status'),
      review: json['review'] as String? ?? '',
      skill: json['skill'] as String? ?? 'letter_sound',
      rotateSets: json['rotateSets'] as bool? ?? false,
      rounds: rounds,
      items: items,
      sets: sets,
    );
  }

  /// Checks the optional `sets`: lists of item ids, at least 2 per set, that
  /// together hold every item exactly once, and never two items with the same
  /// sound (a round must have one right answer).
  static List<List<String>>? _parseSets(Object? raw, List<LetterItem> items) {
    if (raw == null) return null;
    if (raw is! List || raw.isEmpty) {
      throw const FormatException('"sets" must be a non-empty list.');
    }
    final byId = {for (final item in items) item.id: item};
    final seen = <String>{};
    final sets = <List<String>>[];
    for (final rawSet in raw) {
      if (rawSet is! List || rawSet.length < 2) {
        throw const FormatException('Each set needs at least 2 item ids.');
      }
      final ids = [for (final id in rawSet) id.toString()];
      final sounds = <String>{};
      for (final id in ids) {
        final item = byId[id];
        if (item == null) throw FormatException('Unknown id "$id" in sets.');
        if (!seen.add(id)) throw FormatException('"$id" is in two sets.');
        if (!sounds.add(item.sound)) {
          throw FormatException('Two items in one set sound like "$id".');
        }
      }
      sets.add(List.unmodifiable(ids));
    }
    if (seen.length != items.length) {
      throw const FormatException('Every item must be in a set.');
    }
    return List.unmodifiable(sets);
  }

  static String assetPath(
    String language, {
    String activity = 'letter_sounds',
  }) => 'assets/content/$activity/$language.json';

  static Future<LetterSoundsPack> load(
    String language, {
    String activity = 'letter_sounds',
    AssetBundle? bundle,
  }) async {
    final text = await (bundle ?? rootBundle).loadString(
      assetPath(language, activity: activity),
    );
    return LetterSoundsPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final String id;
  final String template;
  final String language;

  /// `draft` until reviewed by a native-speaking teacher, then `reviewed`.
  final String status;

  /// Who still has to check the content, e.g. "pending native-speaker review".
  final String review;

  /// Skill name in progress ids, e.g. `letter_sound` or `haraka`.
  final String skill;

  /// Each new game moves on to the next set that is not mastered, so a child
  /// soon meets the whole alphabet. Otherwise sets unlock one by one.
  final bool rotateSets;

  /// Rounds in one play session.
  final int rounds;
  final List<LetterItem> items;
  final List<List<String>>? _sets;

  /// Number of letter sets, taught in order. A pack without `sets` has one.
  int get setCount => _sets?.length ?? 1;

  /// The letters of set [index], in pack order.
  List<LetterItem> setItems(int index) {
    final sets = _sets;
    if (sets == null) return items;
    final ids = sets[index].toSet();
    return [
      for (final item in items)
        if (ids.contains(item.id)) item,
    ];
  }

  /// The set to play, among those that still have a letter the child has not
  /// mastered: the first one, or with [turn] the next ones in order, round and
  /// round. Once every letter is mastered, a set chosen by [reviewIndex] (for
  /// example a random number) is played for review.
  int currentSet(Set<String> masteredIds, {int turn = 0, int reviewIndex = 0}) {
    final open = [
      for (var i = 0; i < setCount; i++)
        if (setItems(i).any((item) => !masteredIds.contains(item.id))) i,
    ];
    if (open.isEmpty) return reviewIndex % setCount;
    return open[turn % open.length];
  }

  /// Skill id used for progress, e.g. `en.letter_sound.s`.
  String skillId(LetterItem item) => '$language.$skill.${item.id}';

  /// Clips live in `assets/audio/<language>/<pack id>/`.
  String soundClip(LetterItem item) =>
      'assets/audio/$language/$id/${item.id}_sound.mp3';

  String wordClip(LetterItem item) =>
      'assets/audio/$language/$id/${item.id}_word.mp3';
}

String _requireString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Missing or empty "$key".');
  }
  return value;
}
