import 'dart:convert';

import 'package:flutter/services.dart';

/// Shapes the app can draw.
enum ShapeKind { circle, square, triangle, star, heart, rectangle }

/// One named shape, with its words in each language.
class ShapeItem {
  const ShapeItem({
    required this.kind,
    required this.words,
    this.definite = const {},
  });

  factory ShapeItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final words = json['words'];
    if (id is! String || words is! Map) {
      throw const FormatException('A shape needs an id and words.');
    }
    final kind = ShapeKind.values.where((k) => k.name == id);
    if (kind.isEmpty) throw FormatException('Unknown shape "$id".');
    return ShapeItem(
      kind: kind.first,
      words: Map<String, String>.from(words),
      definite: Map<String, String>.from(json['the'] as Map? ?? const {}),
    );
  }

  final ShapeKind kind;
  final Map<String, String> words;
  final Map<String, String> definite;

  String get id => kind.name;
  String word(String language) => words[language] ?? words['en'] ?? id;
  String the(String language) => definite[language] ?? word(language);
}

class ShapesPack {
  const ShapesPack(this.items);

  factory ShapesPack.fromJson(Map<String, dynamic> json) {
    final items = [
      for (final item in json['items'] as List)
        ShapeItem.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    if (items.map((i) => i.id).toSet().length != items.length) {
      throw const FormatException('Shape ids must be unique.');
    }
    return ShapesPack(items);
  }

  static const String assetPath = 'assets/content/shapes/shapes.json';

  static Future<ShapesPack> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath);
    return ShapesPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final List<ShapeItem> items;

  String wordClip(String language, ShapeItem item) =>
      'assets/audio/$language/shapes/${item.id}.mp3';
}
