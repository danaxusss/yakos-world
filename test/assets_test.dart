import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Folders listed under `flutter: assets:` in pubspec.yaml.
Set<String> listedFolders() {
  final lines = File('pubspec.yaml').readAsLinesSync();
  final start = lines.indexWhere((l) => l.trim() == 'assets:');
  final out = <String>{};
  for (final line in lines.skip(start + 1)) {
    final t = line.trim();
    if (t.isEmpty || t.startsWith('#')) continue;
    if (!t.startsWith('- ')) break;
    out.add(t.substring(2).trim());
  }
  return out;
}

void main() {
  final listed = listedFolders();

  test('every listed asset folder exists', () {
    for (final path in listed.where((p) => p.endsWith('/'))) {
      expect(Directory(path).existsSync(), isTrue, reason: path);
    }
  });

  test('every folder under assets/ that holds files is listed', () {
    // Flutter does not include subfolders of a listed folder, so a missing
    // line means files (for example recorded voice clips) silently vanish.
    final missing = <String>[];
    for (final entity in Directory('assets').listSync(recursive: true)) {
      if (entity is! File) continue;
      final dir = '${entity.parent.path.replaceAll(r'\', '/')}/';
      if (dir.startsWith('assets/fonts/')) continue; // declared under fonts:
      if (!listed.contains(dir)) missing.add(dir);
    }
    expect(missing.toSet(), isEmpty);
  });
}
