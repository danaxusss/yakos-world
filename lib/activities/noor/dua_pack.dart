import 'dart:convert';

import 'package:flutter/services.dart';

import '../../content/letter_sounds_pack.dart' show ChoiceItem;

/// One daily du'a and the moment of Yako's day when we say it.
class DuaItem implements ChoiceItem {
  const DuaItem({
    required this.id,
    required this.picture,
    required this.arabic,
    required this.source,
    required this.scene,
  });

  factory DuaItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final arabic = json['arabic'];
    final source = json['source'];
    final scene = json['scene'];
    if (id is! String ||
        arabic is! String ||
        arabic.isEmpty ||
        source is! String ||
        source.isEmpty ||
        scene is! Map) {
      throw const FormatException(
        "A du'a needs an id, its Arabic text, its source and a scene.",
      );
    }
    return DuaItem(
      id: id,
      picture: (json['picture'] as String?) ?? id,
      arabic: arabic,
      source: source,
      scene: Map<String, String>.from(scene),
    );
  }

  @override
  final String id;
  final String picture;

  /// The du'a with full tashkeel. Always shown and spoken in Arabic.
  final String arabic;

  /// Hadith reference, for the reviewer and for parents.
  final String source;

  /// "Before eating, we say: ..." in each language.
  final Map<String, String> scene;

  @override
  String get glyph => arabic;

  String sceneText(String language) => scene[language] ?? scene['en'] ?? id;
}

class DuaPack {
  const DuaPack({required this.items, required this.reviewed});

  factory DuaPack.fromJson(Map<String, dynamic> json) {
    final items = [
      for (final i in json['items'] as List)
        DuaItem.fromJson(Map<String, dynamic>.from(i as Map)),
    ];
    if (items.length < 2) {
      throw const FormatException("A du'a pack needs at least two items.");
    }
    if (items.map((i) => i.id).toSet().length != items.length) {
      throw const FormatException('Item ids must be unique.');
    }
    return DuaPack(items: items, reviewed: json['review'] != 'pending');
  }

  static const String assetPath = 'assets/content/noor/duas.json';

  static Future<DuaPack> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath);
    return DuaPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final List<DuaItem> items;
  final bool reviewed;

  /// The du'a recited by a native Arabic speaker, the same in every language.
  String duaClip(DuaItem item) => 'assets/audio/ar/dua/${item.id}.mp3';

  String sceneClip(String language, DuaItem item) =>
      'assets/audio/$language/dua/${item.id}_scene.mp3';
}
