import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/music/song_box_pack.dart';
import 'package:yakos_world/parent/credits_screen.dart';

SongItem _song(String id, {String? language}) => SongItem(
  id: id,
  titles: const {'en': 'T', 'ar': 'T', 'fr': 'T'},
  picture: 'assets/pictures/songs/star.png',
  color: const Color(0xFF000000),
  clip: 'assets/audio/songs/$id.mp3',
  language: language,
);

void main() {
  final credits = Credit.parse(File(Credit.assetPath).readAsStringSync());
  final pack = SongBoxPack.fromJson(
    jsonDecode(File(SongBoxPack.assetPath).readAsStringSync())
        as Map<String, dynamic>,
  );

  test('every song plays a credited file that exists', () {
    for (final song in pack.songs) {
      if (!song.testing) {
        expect(File(song.clip).existsSync(), isTrue, reason: song.clip);
      }
      expect(credits.any((c) => c.covers(song.clip)), isTrue, reason: song.id);
    }
  });

  test('the world-map music is credited', () {
    expect(
      credits.any((c) => c.covers('assets/audio/music/good_morning.mp3')),
      isTrue,
    );
  });

  test('songs and music use only licences that fit CC BY-SA', () {
    const allowed = {
      'Public domain',
      'CC0 1.0',
      'CC BY 3.0',
      'CC BY 4.0',
      'CC BY-SA 3.0',
      'CC BY-SA 4.0',
    };
    for (final credit in credits) {
      if (credit.files.every(
        (f) => f.startsWith('assets/audio/songs/testing/'),
      )) {
        expect(credit.licence, 'Permission pending', reason: credit.work);
        continue;
      }
      final isSong = credit.files.any(
        (f) =>
            f.startsWith('assets/audio/songs/') ||
            f == 'assets/audio/music/good_morning.mp3',
      );
      if (isSong) {
        expect(allowed, contains(credit.licence), reason: credit.work);
      }
    }
  });

  test('a song waiting for permission shows only when it is bundled', () {
    for (final song in pack.songs) {
      expect(
        song.testing,
        song.clip.startsWith('assets/audio/songs/testing/'),
        reason: song.id,
      );
    }
    final waiting = pack.songs.firstWhere((s) => s.testing);
    expect(pack.withBundled({}).songs, isNot(contains(waiting)));
    expect(pack.withBundled({waiting.clip}).songs, contains(waiting));
    expect(
      pack.withBundled({}).songs.length,
      pack.songs.where((s) => !s.testing).length,
    );
  });

  test("songs in the child's language come first, then tunes", () {
    final box = SongBoxPack(
      songs: [
        _song('a', language: 'en'),
        _song('c'),
        _song('b', language: 'fr'),
      ],
    );
    expect(box.forLanguage('fr').map((s) => s.id), ['b', 'c', 'a']);
    expect(box.forLanguage('ar').map((s) => s.id), ['c', 'a', 'b']);
  });

  test('a song without a title in every language is refused', () {
    expect(
      () => SongItem.fromJson({
        'id': 'x',
        'picture': 'assets/pictures/songs/star.png',
        'color': '#000000',
        'clip': 'assets/audio/songs/x.mp3',
        'title': {'en': 'X'},
      }),
      throwsFormatException,
    );
  });
}
