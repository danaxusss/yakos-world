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

  test('sticker pictures belong to real games', () {
    // A new game may ship before its sticker is drawn (it then shows its
    // icon), but every sticker picture must match a game id.
    final ids = {
      for (final island in worldIslands)
        for (final activity in island.activities) activity.id,
    };
    final dir = Directory('assets/pictures/stickers/games');
    final files = dir.listSync().whereType<File>().map((f) => f.path).toList();
    expect(files, isNotEmpty);
    for (final path in files) {
      final id = path.split('/').last.replaceAll('.png', '');
      expect(ids, contains(id), reason: '$path has no game');
      expectPicture(stickerPicture(id));
    }
  });

  test('every island has a map picture', () {
    for (final island in worldIslands) {
      expectPicture(islandPicture(island.id));
    }
  });
}
