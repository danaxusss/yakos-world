import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/art/stamp_screen.dart';
import 'package:yakos_world/activities/art/stamps.dart';
import 'package:yakos_world/activities/story/story_objects.dart';
import 'package:yakos_world/activities/story/story_pack.dart';

void main() {
  test('every story scene and stamp background has its picture', () {
    final paths = [
      for (final scene in storyScenes.keys) storyScenePicture(scene),
      for (final b in StampBackground.values) stampBackgroundPicture(b),
    ];
    for (final path in paths) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });
}
