import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/widgets/emoji_picture.dart';

/// Every emoji the app may draw has its bundled OpenMoji picture.
void main() {
  // One emoji: a pictographic code point, then any variation selector,
  // skin tone or zero-width-joined parts.
  final emojiPattern = RegExp(
    r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B50}\u{2B55}]'
    r'(?:[\u{FE0F}\u{1F3FB}-\u{1F3FF}]|\u{200D}'
    r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}])*',
    unicode: true,
  );

  test('openMojiPath names files by code point', () {
    expect(openMojiPath('🐱'), 'assets/pictures/openmoji/1f431.png');
    expect(openMojiPath('☁️'), 'assets/pictures/openmoji/2601.png');
    expect(openMojiPath('🕳️'), 'assets/pictures/openmoji/1f573.png');
  });

  test('the OpenMoji folder is bundled and credited', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('- $openMojiFolder\n'),
    );
    expect(
      File('assets/content/credits/credits.json').readAsStringSync(),
      contains('"$openMojiFolder"'),
    );
  });

  Set<String> usedEmoji() {
    final used = <String>{};
    for (final folder in ['lib', 'assets/content']) {
      for (final file in Directory(folder).listSync(recursive: true)) {
        if (file is! File) continue;
        if (!file.path.endsWith('.dart') && !file.path.endsWith('.json')) {
          continue;
        }
        final text = file.readAsStringSync();
        used.addAll(emojiPattern.allMatches(text).map((m) => m[0]!));
      }
    }
    return used;
  }

  test('every emoji in code and content has its OpenMoji picture', () {
    final used = usedEmoji();
    expect(used, isNotEmpty);
    for (final emoji in used) {
      expect(
        File(openMojiPath(emoji)).existsSync(),
        isTrue,
        reason: '$emoji needs ${openMojiPath(emoji)}',
      );
    }
  });

  test('only OpenMoji pictures in use are bundled', () {
    final used = usedEmoji().map(openMojiPath).toSet();
    // Content packs may also name an OpenMoji picture by its path.
    final pathPattern = RegExp(
      '${RegExp.escape(openMojiFolder)}[0-9a-f-]+\\.png',
    );
    for (final folder in ['lib', 'assets/content']) {
      for (final file in Directory(folder).listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.json')) continue;
        used.addAll(
          pathPattern.allMatches(file.readAsStringSync()).map((m) => m[0]!),
        );
      }
    }
    final bundled = Directory(openMojiFolder)
        .listSync()
        .map((f) => f.path.replaceAll(r'\', '/'))
        .toSet();
    expect(bundled.difference(used), isEmpty);
  });
}
