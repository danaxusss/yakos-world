import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/music/song_box_pack.dart';
import 'package:yakos_world/parent/credits_screen.dart';

void main() {
  final credits = Credits.parse(File(Credits.assetPath).readAsStringSync());
  final credited = {for (final c in credits) ...c.files};
  final pack = SongBoxPack.fromJson(
    jsonDecode(File(SongBoxPack.assetPath).readAsStringSync())
        as Map<String, dynamic>,
  );

  test('every credited file exists', () {
    for (final file in credited) {
      expect(File(file).existsSync(), isTrue, reason: file);
    }
  });

  test('every third-party song and music file is credited', () {
    final shipped = [
      for (final dir in ['assets/audio/songs', 'assets/audio/music'])
        for (final f in Directory(dir).listSync())
          if (f is File) f.path.replaceAll(r'\', '/'),
    ];
    // Our own loop, made by tools/audio/make_sounds.py.
    const ownWork = {'assets/audio/music/island_breeze.mp3'};
    final missing = shipped.where(
      (f) => !credited.contains(f) && !ownWork.contains(f),
    );
    expect(missing, isEmpty);
  });

  test('the background music is credited', () {
    expect(credited, contains('assets/audio/music/good_morning.mp3'));
  });

  test('every song plays a credited file that exists', () {
    for (final song in pack.songs) {
      expect(credited, contains(song.clip), reason: song.id);
      expect(File(song.clip).existsSync(), isTrue, reason: song.clip);
    }
  });

  test('songs in the child\'s language come first, then tunes', () {
    const en = SongItem(
      id: 'a',
      titles: {'en': 'A', 'ar': 'A', 'fr': 'A'},
      picture: '⭐',
      color: Color(0xFF000000),
      clip: 'assets/audio/songs/a.mp3',
      language: 'en',
    );
    const fr = SongItem(
      id: 'b',
      titles: {'en': 'B', 'ar': 'B', 'fr': 'B'},
      picture: '⭐',
      color: Color(0xFF000000),
      clip: 'assets/audio/songs/b.mp3',
      language: 'fr',
    );
    const tune = SongItem(
      id: 'c',
      titles: {'en': 'C', 'ar': 'C', 'fr': 'C'},
      picture: '⭐',
      color: Color(0xFF000000),
      clip: 'assets/audio/songs/c.mp3',
    );
    const box = SongBoxPack(songs: [en, tune, fr]);
    expect(box.forLanguage('fr').map((s) => s.id), ['b', 'c', 'a']);
    expect(box.forLanguage('ar').map((s) => s.id), ['c', 'a', 'b']);
  });

  test('a song without a title in every language is refused', () {
    expect(
      () => SongItem.fromJson({
        'id': 'x',
        'picture': '⭐',
        'color': '#000000',
        'clip': 'assets/audio/songs/x.mp3',
        'title': {'en': 'X'},
      }),
      throwsFormatException,
    );
  });

  test('non-commercial or no-derivatives licences are refused', () {
    expect(
      () => CreditEntry.fromJson({
        'work': 'W',
        'author': 'A',
        'licence': 'CC BY-NC 4.0',
        'source': 'https://example.org',
        'files': ['assets/audio/songs/w.mp3'],
      }),
      throwsFormatException,
    );
  });
}
