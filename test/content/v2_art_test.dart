import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/noor/noor_quiz_screen.dart';
import 'package:yakos_world/activities/values/values_activities.dart';
import 'package:yakos_world/activities/zoo/baby_animals.dart';
import 'package:yakos_world/rewards/stickers.dart';

void main() {
  test('every v2 game picture the code names exists', () {
    final paths = <String>{
      ...noorQuizArt.values,
      ...valuesArt.values,
      stickerFrame,
      for (final v in [1, 2, 5, 10]) 'assets/pictures/money/coin_$v.png',
    };
    for (final path in paths) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });

  test('every baby animal pair has both pictures', () async {
    final json = File('assets/content/zoo/baby_animals.json')
        .readAsStringSync();
    final pack = BabyAnimalsPack.fromJson(
      jsonDecode(json) as Map<String, dynamic>,
    );
    for (final pair in pack.pairs) {
      for (final path in [pair.fromArt, pair.toArt]) {
        expect(path, isNotNull, reason: pair.id);
        expect(File(path!).existsSync(), isTrue, reason: path);
      }
    }
  });
}
