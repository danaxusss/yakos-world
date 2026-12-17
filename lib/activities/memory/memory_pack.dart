import 'dart:convert';

import 'package:flutter/services.dart';

/// One picture in the memory game, with its word in each language.
class MemoryItem {
  const MemoryItem({required this.id, required this.words});

  factory MemoryItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final words = json['words'];
    if (id is! String || id.isEmpty || words is! Map) {
      throw const FormatException('A memory item needs an id and words.');
    }
    return MemoryItem(id: id, words: Map<String, String>.from(words));
  }

  final String id;
  final Map<String, String> words;

  String word(String language) => words[language] ?? words['en'] ?? id;
}

class MemoryPack {
  const MemoryPack({required this.id, required this.items});

  factory MemoryPack.fromJson(Map<String, dynamic> json) {
    final items = [
      for (final item in json['items'] as List)
        MemoryItem.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    if (items.map((i) => i.id).toSet().length != items.length) {
      throw const FormatException('Item ids must be unique.');
    }
    return MemoryPack(id: json['id'] as String, items: items);
  }

  static const String assetPath = 'assets/content/memory/pictures.json';

  static Future<MemoryPack> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath);
    return MemoryPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final String id;
  final List<MemoryItem> items;

  String wordClip(String language, MemoryItem item) =>
      'assets/audio/$language/memory/${item.id}.mp3';
}
