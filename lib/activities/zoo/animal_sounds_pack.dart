import 'dart:convert';

import 'package:flutter/services.dart';

import '../../content/letter_sounds_pack.dart' show PictureChoiceItem;
import '../../widgets/picture_art.dart' show picturePath;

/// One animal: its picture, its name and the word for its sound.
class AnimalItem implements PictureChoiceItem {
  const AnimalItem({
    required this.id,
    required this.picture,
    required this.words,
    required this.sounds,
  });

  factory AnimalItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final picture = json['picture'];
    final words = json['words'];
    final sounds = json['sounds'];
    if (id is! String ||
        picture is! String ||
        words is! Map ||
        sounds is! Map) {
      throw const FormatException(
        'An animal needs an id, a picture, words and sounds.',
      );
    }
    return AnimalItem(
      id: id,
      picture: picture,
      words: Map<String, String>.from(words),
      sounds: Map<String, String>.from(sounds),
    );
  }

  @override
  final String id;

  /// Name of the picture in assets/pictures/zoo/.
  final String picture;
  final Map<String, String> words;
  final Map<String, String> sounds;

  /// Animals are shown as pictures, never as text.
  @override
  String get glyph => '';

  @override
  String get pictureAsset => picturePath('zoo', picture);

  String word(String language) => words[language] ?? words['en'] ?? id;
  String sound(String language) => sounds[language] ?? sounds['en'] ?? id;
}

class AnimalSoundsPack {
  const AnimalSoundsPack({
    required this.id,
    required this.rounds,
    required this.items,
  });

  factory AnimalSoundsPack.fromJson(Map<String, dynamic> json) {
    final items = [
      for (final item in json['items'] as List)
        AnimalItem.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    if (items.map((i) => i.id).toSet().length != items.length) {
      throw const FormatException('Animal ids must be unique.');
    }
    if (items.length < 4) {
      throw const FormatException('Animal sounds needs at least 4 animals.');
    }
    return AnimalSoundsPack(
      id: json['id'] as String,
      rounds: json['rounds'] as int? ?? 5,
      items: items,
    );
  }

  static const String assetPath = 'assets/content/zoo/animal_sounds.json';

  static Future<AnimalSoundsPack> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath);
    return AnimalSoundsPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final String id;
  final int rounds;
  final List<AnimalItem> items;

  /// A real recording of the animal; the same in every language.
  String soundClip(AnimalItem item) => 'assets/audio/animals/${item.id}.mp3';

  String wordClip(String language, AnimalItem item) =>
      'assets/audio/$language/animals/${item.id}.mp3';
}
