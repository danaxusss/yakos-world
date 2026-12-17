import 'dart:convert';

import 'package:flutter/services.dart';

import '../../audio/synth.dart';

/// One thing a child can tap to make a sound.
class SoundPadItem {
  const SoundPadItem({
    required this.id,
    required this.timbre,
    required this.note,
    required this.color,
  });

  factory SoundPadItem.fromJson(
    Map<String, dynamic> json, {
    Timbre defaultTimbre = Timbre.marimba,
  }) {
    final id = json['id'];
    final note = json['note'];
    final color = json['color'];
    if (id is! String || note is! String || color is! String) {
      throw const FormatException('A pad needs an id, a note and a color.');
    }
    Synth.frequency(note); // Throws on a bad note name.
    final timbre = json['timbre'];
    return SoundPadItem(
      id: id,
      timbre: timbre is String ? Timbre.fromName(timbre) : defaultTimbre,
      note: note,
      color: parseHexColor(color),
    );
  }

  final String id;
  final Timbre timbre;
  final String note;
  final Color color;
}

Color parseHexColor(String hex) {
  final match = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(hex);
  if (match == null) throw FormatException('Bad colour "$hex".');
  return Color(0xFF000000 | int.parse(match[1]!, radix: 16));
}

/// The instruments of the music pad: xylophone bars and round pads.
class SoundPadPack {
  const SoundPadPack({
    required this.id,
    required this.bars,
    required this.pads,
  });

  factory SoundPadPack.fromJson(Map<String, dynamic> json) {
    List<SoundPadItem> read(String key) => [
      for (final item in (json[key] as List? ?? const []))
        SoundPadItem.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    final bars = read('bars');
    final pads = read('pads');
    final ids = [...bars, ...pads].map((i) => i.id).toList();
    if (ids.toSet().length != ids.length) {
      throw const FormatException('Pad ids must be unique.');
    }
    if (bars.length < 3) {
      throw const FormatException('A sound pad needs at least 3 bars.');
    }
    return SoundPadPack(id: json['id'] as String, bars: bars, pads: pads);
  }

  static const String assetPath = 'assets/content/music/sound_pad.json';

  static Future<SoundPadPack> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath);
    return SoundPadPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final String id;
  final List<SoundPadItem> bars;
  final List<SoundPadItem> pads;
}
