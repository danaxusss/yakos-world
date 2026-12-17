import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/memory/memory_screen.dart';
import 'package:yakos_world/activities/noor/dua_screen.dart';
import 'package:yakos_world/activities/noor/kind_choice_screen.dart';
import 'package:yakos_world/activities/noor/noor_activities.dart';
import 'package:yakos_world/activities/zoo/animal_sounds_pack.dart';

/// Every picture a game asks for is drawn, and listed in pubspec.yaml.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final pubspec = File('pubspec.yaml').readAsStringSync();

  void expectPicture(String path) {
    expect(File(path).existsSync(), isTrue, reason: '$path is missing');
    final folder = path.substring(0, path.lastIndexOf('/') + 1);
    expect(pubspec, contains('- $folder\n'), reason: '$folder not in pubspec');
  }

  test('memory, du\'a, kind choice, wudu and salah pictures exist', () {
    for (final pictures in [
      memoryPictures,
      duaScenes,
      kindPictures,
      wuduPictures,
      salahPictures,
    ]) {
      pictures.values.forEach(expectPicture);
    }
  });

  test('every zoo animal has a picture', () async {
    final pack = await AnimalSoundsPack.load();
    for (final animal in pack.items) {
      expect(animal.pictureAsset, endsWith('${animal.picture}.png'));
      expectPicture(animal.pictureAsset);
    }
  });
}
