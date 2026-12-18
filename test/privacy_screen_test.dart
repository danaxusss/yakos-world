import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/parent/privacy_screen.dart';

void main() {
  test('parses headings, bullets, bold and drops HTML tags', () {
    final blocks = PrivacyPolicy.parse(
      '<div dir="rtl">\n\n# Title\n\n_Version 1_\n\n## Part\n\n'
      '- **Bold:** rest\nPlain line.\n\n</div>\n',
    );
    expect(blocks.map((b) => b.kind), [
      PolicyBlockKind.title,
      PolicyBlockKind.paragraph,
      PolicyBlockKind.heading,
      PolicyBlockKind.bullet,
      PolicyBlockKind.paragraph,
    ]);
    expect(blocks[1].text, 'Version 1');
    expect(blocks[3].spans, ['', 'Bold:', ' rest']);
  });

  test('falls back to English for other languages', () {
    expect(PrivacyPolicy.assetPath('ar'), 'docs/privacy/ar.md');
    expect(PrivacyPolicy.assetPath('de'), 'docs/privacy/en.md');
  });

  test('every bundled policy parses into a title and sections', () {
    for (final lang in PrivacyPolicy.languages) {
      final blocks = PrivacyPolicy.parse(
        File(PrivacyPolicy.assetPath(lang)).readAsStringSync(),
      );
      expect(blocks.first.kind, PolicyBlockKind.title, reason: lang);
      expect(
        blocks.where((b) => b.kind == PolicyBlockKind.heading).length,
        greaterThanOrEqualTo(5),
        reason: lang,
      );
      expect(blocks.any((b) => b.text.contains('<')), isFalse, reason: lang);
    }
  });
}
