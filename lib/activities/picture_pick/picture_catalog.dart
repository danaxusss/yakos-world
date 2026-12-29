import 'dart:convert';

import 'package:flutter/services.dart';

/// A picture a child can pick: an existing picture card with its word in
/// each language and the clip that says it.
class PickPicture {
  const PickPicture({
    required this.id,
    required this.asset,
    required this.category,
    required this.words,
    required this.clipFolder,
  });

  final String id;

  /// Full asset path of the PNG, e.g. `assets/pictures/zoo/cat.png`.
  final String asset;

  /// `animals` or `things`: older children get look-alike choices from the
  /// same category.
  final String category;
  final Map<String, String> words;

  /// Voice clip folder of the word: `memory` or `animals`.
  final String clipFolder;

  String word(String language) => words[language] ?? words['en'] ?? id;

  String wordClip(String language) =>
      'assets/audio/$language/$clipFolder/$id.mp3';

  @override
  String toString() => 'PickPicture($id)';
}

/// Every picture card the picture-pick games can use, read from the packs
/// that already own them (memory cards, zoo sounds and animal homes), so a new picture
/// added there shows up here with no new code.
class PictureCatalog {
  PictureCatalog(List<PickPicture> pictures)
    : pictures = List.unmodifiable(pictures),
      _byId = {for (final p in pictures) p.id: p};

  static const String memoryPack = 'assets/content/memory/pictures.json';
  static const String zooPack = 'assets/content/zoo/animal_sounds.json';
  static const String homesPack = 'assets/content/zoo/homes.json';

  /// Builds the catalogue from the packs' JSON. A picture in several (the
  /// bee) is kept once, as an animal.
  factory PictureCatalog.fromJson({
    required Map<String, dynamic> memory,
    required Map<String, dynamic> zoo,
    required Map<String, dynamic> homes,
  }) {
    final pictures = <String, PickPicture>{};
    for (final raw in [...zoo['items'] as List, ...homes['items'] as List]) {
      final item = Map<String, dynamic>.from(raw as Map);
      final id = item['id'] as String;
      pictures[id] = PickPicture(
        id: id,
        asset: 'assets/pictures/zoo/${item['picture'] ?? id}.png',
        category: 'animals',
        words: Map<String, String>.from(item['words'] as Map),
        clipFolder: 'animals',
      );
    }
    for (final raw in memory['items'] as List) {
      final item = Map<String, dynamic>.from(raw as Map);
      final id = item['id'] as String;
      pictures.putIfAbsent(
        id,
        () => PickPicture(
          id: id,
          asset: 'assets/pictures/memory/$id.png',
          category: 'things',
          words: Map<String, String>.from(item['words'] as Map),
          clipFolder: 'memory',
        ),
      );
    }
    return PictureCatalog(pictures.values.toList());
  }

  static Future<PictureCatalog> load({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    final memory = jsonDecode(await b.loadString(memoryPack));
    final zoo = jsonDecode(await b.loadString(zooPack));
    final homes = jsonDecode(await b.loadString(homesPack));
    return PictureCatalog.fromJson(
      memory: memory as Map<String, dynamic>,
      zoo: zoo as Map<String, dynamic>,
      homes: homes as Map<String, dynamic>,
    );
  }

  final List<PickPicture> pictures;
  final Map<String, PickPicture> _byId;

  PickPicture? byId(String id) => _byId[id];

  PickPicture operator [](String id) =>
      _byId[id] ?? (throw ArgumentError.value(id, 'id', 'Unknown picture'));
}
