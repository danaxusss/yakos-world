import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/rewards/stickers.dart';
import 'package:yakos_world/world/world.dart';

/// Every game has its illustrated sticker and every island its picture, and
/// their folders are listed in pubspec.yaml.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final pubspec = File('pubspec.yaml').readAsStringSync();

  void expectPicture(String path) {
    expect(File(path).existsSync(), isTrue, reason: '$path is missing');
    final folder = path.substring(0, path.lastIndexOf('/') + 1);
    expect(pubspec, contains('- $folder\n'), reason: '$folder not in pubspec');
  }

  test('every game has a sticker picture', () {
    for (final island in worldIslands) {
      for (final activity in island.activities) {
        expectPicture(stickerPicture(activity.id));
      }
    }
  });

  test('every island has a map picture', () {
    for (final island in worldIslands) {
      expectPicture(islandPicture(island.id));
    }
  });
}
