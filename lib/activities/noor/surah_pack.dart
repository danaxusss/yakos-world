import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

/// One ayah, exactly as in the source mushaf data (end-of-ayah number
/// included). Never edit this text.
class Ayah {
  const Ayah({required this.number, required this.text});

  final int number;
  final String text;

  /// Number of words, used to pace the read-along when no recitation clip
  /// exists yet. The ayah number at the end is not counted.
  int get wordCount => max(1, text.trim().split(RegExp(r'\s+')).length - 1);
}

class Surah {
  const Surah({
    required this.number,
    required this.nameAr,
    required this.nameEn,
    required this.ayat,
  });

  factory Surah.fromJson(Map<String, dynamic> json) {
    final ayat = [
      for (final a in json['ayat'] as List)
        Ayah(number: (a as Map)['number'] as int, text: a['text'] as String),
    ];
    if (ayat.isEmpty) throw const FormatException('A surah needs ayat.');
    return Surah(
      number: json['number'] as int,
      nameAr: (json['name_ar'] as String).trim(),
      nameEn: (json['name_en'] as String).trim(),
      ayat: ayat,
    );
  }

  final int number;

  /// Name in the Warsh Uthmanic font's encoding, shown with that font.
  final String nameAr;

  /// Transliterated name, shown in English and French.
  final String nameEn;
  final List<Ayah> ayat;
}

/// Short surahs copied verbatim from the KFGQPC Warsh data by
/// `tool/quran/extract_warsh.py`.
class SurahPack {
  const SurahPack({
    required this.riwaya,
    required this.sourceName,
    required this.reviewed,
    required this.surahs,
  });

  factory SurahPack.fromJson(Map<String, dynamic> json) {
    final surahs = [
      for (final s in json['surahs'] as List)
        Surah.fromJson(Map<String, dynamic>.from(s as Map)),
    ];
    if (surahs.map((s) => s.number).toSet().length != surahs.length) {
      throw const FormatException('Surah numbers must be unique.');
    }
    final source = json['source'];
    if (source is! Map || source['name'] is! String) {
      throw const FormatException('Quran text needs its source.');
    }
    return SurahPack(
      riwaya: json['riwaya'] as String,
      sourceName: source['name'] as String,
      reviewed: json['review'] == 'approved',
      surahs: surahs,
    );
  }

  static const String assetPath = 'assets/content/noor/surahs.json';

  static Future<SurahPack> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath);
    return SurahPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  /// `warsh` by default (as read in Morocco).
  final String riwaya;
  final String sourceName;

  /// False until a qualified teacher or scholar has approved the pack.
  final bool reviewed;
  final List<Surah> surahs;

  /// Recitation by a qualified qari, one clip per ayah, for example
  /// `assets/audio/quran/warsh/001001.mp3`.
  String ayahClip(Surah surah, Ayah ayah) => _clip(surah, ayah.number);

  /// Optional: a child saying the ayah back after the reciter, for example
  /// `assets/audio/quran/warsh/001001_echo.mp3`.
  String echoClip(Surah surah, Ayah ayah) =>
      _clip(surah, ayah.number, suffix: '_echo');

  /// Optional: the basmala recited before the first ayah (line 000).
  String basmalaClip(Surah surah) => _clip(surah, 0);
  String basmalaEchoClip(Surah surah) => _clip(surah, 0, suffix: '_echo');

  String _clip(Surah surah, int line, {String suffix = ''}) =>
      'assets/audio/quran/$riwaya/'
      '${surah.number.toString().padLeft(3, '0')}'
      '${line.toString().padLeft(3, '0')}$suffix.mp3';
}
