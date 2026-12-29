import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/parent/credits_screen.dart';

void main() {
  final credits = Credit.parse(File(Credit.assetPath).readAsStringSync());

  test('every third-party sound file is credited', () {
    // These folders hold only CC0 recordings from other people.
    // songs/ and music/ hold openly licensed work by other people, except
    // our own synthesised loop.
    const ownWork = {
      'assets/audio/music/island_breeze.mp3',
      'assets/audio/sfx/intro.wav',
    };
    for (final folder in [
      'assets/audio/sfx',
      'assets/audio/animals',
      'assets/audio/songs',
      'assets/audio/music',
    ]) {
      for (final file in Directory(folder).listSync().whereType<File>()) {
        final path = file.path.replaceAll(r'\', '/');
        if (path.endsWith('.gitkeep') || ownWork.contains(path)) continue;
        expect(credits.any((c) => c.covers(path)), isTrue, reason: path);
      }
    }
  });

  test('every credited file exists', () {
    for (final credit in credits) {
      for (final prefix in credit.files) {
        final dir = Directory(prefix.substring(0, prefix.lastIndexOf('/')));
        final found =
            dir.existsSync() &&
            dir.listSync().any(
              (e) => e.path.replaceAll(r'\', '/').startsWith(prefix),
            );
        expect(found, isTrue, reason: prefix);
      }
    }
  });
}
