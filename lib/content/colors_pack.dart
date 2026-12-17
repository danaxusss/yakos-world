import 'dart:convert';

import 'package:flutter/services.dart';

/// Reads `#RRGGBB`.
Color parseHexColor(String hex) {
  final match = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(hex);
  if (match == null) throw FormatException('Bad colour "$hex".');
  return Color(0xFF000000 | int.parse(match[1]!, radix: 16));
}

/// One named colour, with its word in each language.
class ColorItem {
  const ColorItem({
    required this.id,
    required this.color,
    required this.words,
    this.definite = const {},
  });

  factory ColorItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final hex = json['hex'];
    final words = json['words'];
    if (id is! String || hex is! String || words is! Map) {
      throw const FormatException('A colour needs an id, hex and words.');
    }
    return ColorItem(
      id: id,
      color: parseHexColor(hex),
      words: Map<String, String>.from(words),
      definite: Map<String, String>.from(json['the'] as Map? ?? const {}),
    );
  }

  final String id;
  final Color color;
  final Map<String, String> words;

  /// The form used in a question, such as "le rouge" in "Où est le rouge ?".
  final Map<String, String> definite;

  String word(String language) => words[language] ?? words['en'] ?? id;
  String the(String language) => definite[language] ?? word(language);
}

/// The named colours shared by the creative activities.
class ColorsPack {
  const ColorsPack(this.items);

  factory ColorsPack.fromJson(Map<String, dynamic> json) {
    final items = [
      for (final item in json['items'] as List)
        ColorItem.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    if (items.map((i) => i.id).toSet().length != items.length) {
      throw const FormatException('Colour ids must be unique.');
    }
    return ColorsPack(items);
  }

  static const String assetPath = 'assets/content/colors/colors.json';

  static Future<ColorsPack> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath);
    return ColorsPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final List<ColorItem> items;

  String wordClip(String language, ColorItem item) =>
      'assets/audio/$language/colors/${item.id}.mp3';
}
