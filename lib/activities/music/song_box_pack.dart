import 'dart:convert';

import 'package:flutter/services.dart';

import '../../content/colors_pack.dart' show parseHexColor;

/// One song or tune in the song box.
class SongItem {
  const SongItem({
    required this.id,
    required this.titles,
    required this.picture,
    required this.color,
    required this.clip,
    this.language,
    this.testing = false,
  });

  factory SongItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final picture = json['picture'];
    final color = json['color'];
    final clip = json['clip'];
    final titles = json['title'];
    final language = json['language'];
    if (id is! String ||
        picture is! String ||
        !picture.startsWith('assets/') ||
        color is! String ||
        clip is! String ||
        titles is! Map) {
      throw FormatException(
        'Song "$id" needs an id, picture, color, clip '
        'and title.',
      );
    }
    if (!clip.startsWith('assets/audio/')) {
      throw FormatException('Song "$id": clip must be under assets/audio/.');
    }
    final names = Map<String, String>.from(titles);
    for (final lang in SongBoxPack.languages) {
      if ((names[lang] ?? '').isEmpty) {
        throw FormatException('Song "$id" has no $lang title.');
      }
    }
    if (language != null && !SongBoxPack.languages.contains(language)) {
      throw FormatException('Song "$id": unknown language "$language".');
    }
    return SongItem(
      id: id,
      titles: names,
      picture: picture,
      color: parseHexColor(color),
      clip: clip,
      language: language as String?,
      testing: json['testing'] == true,
    );
  }

  final String id;
  final Map<String, String> titles;

  /// Full asset path, for example `assets/pictures/songs/bells.png`.
  final String picture;
  final Color color;

  /// Asset path of the recording.
  final String clip;

  /// Language that is sung, or null for a tune without words.
  final String? language;

  /// Waiting for the rights holder's permission: the recording is not in the
  /// repository, so only private test builds have it.
  final bool testing;

  bool get isTune => language == null;

  String title(String lang) => titles[lang] ?? titles['en']!;
}

/// Openly licensed songs and tunes (see assets/content/credits/credits.json).
class SongBoxPack {
  const SongBoxPack({required this.songs});

  static const List<String> languages = ['en', 'ar', 'fr'];

  factory SongBoxPack.fromJson(Map<String, dynamic> json) {
    final songs = [
      for (final item in (json['songs'] as List? ?? const []))
        SongItem.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    final ids = songs.map((s) => s.id).toList();
    if (ids.toSet().length != ids.length) {
      throw const FormatException('Song ids must be unique.');
    }
    if (songs.isEmpty) throw const FormatException('The song box is empty.');
    return SongBoxPack(songs: songs);
  }

  static const String assetPath = 'assets/content/music/song_box.json';

  static Future<SongBoxPack> load({AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    final text = await assets.loadString(assetPath);
    final pack = SongBoxPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
    if (!pack.songs.any((s) => s.testing)) return pack;
    final manifest = await AssetManifest.loadFromAssetBundle(assets);
    return pack.withBundled(manifest.listAssets().toSet());
  }

  final List<SongItem> songs;

  /// Leaves out testing songs whose recording is not in this build.
  SongBoxPack withBundled(Set<String> assets) => SongBoxPack(
    songs: [
      for (final song in songs)
        if (!song.testing || assets.contains(song.clip)) song,
    ],
  );

  /// Order for a child playing in [lang]: songs sung in their language
  /// first, then tunes without words, then songs in other languages.
  List<SongItem> forLanguage(String lang) => [
    ...songs.where((s) => s.language == lang),
    ...songs.where((s) => s.isTune),
    ...songs.where((s) => !s.isTune && s.language != lang),
  ];
}
