import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/characters/cousins.dart';

void main() {
  final pubspec = File('pubspec.yaml').readAsStringSync();

  for (final cousin in Cousin.values) {
    test('${cousin.name} has every picture, listed in pubspec', () {
      expect(pubspec, contains('- assets/characters/${cousin.name}/\n'));
      for (final picture in [...cousinPoses, ...cousin.valuesPictures]) {
        final path = cousin.asset(picture);
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    });
  }
}
