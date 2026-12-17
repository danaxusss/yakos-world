import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Set<String> keys(String language) {
  final json = jsonDecode(
    File('lib/l10n/app_$language.arb').readAsStringSync(),
  ) as Map<String, dynamic>;
  return json.keys.where((k) => !k.startsWith('@')).toSet();
}

void main() {
  final english = keys('en');

  for (final language in ['ar', 'fr']) {
    test('$language has exactly the English keys', () {
      expect(keys(language), english);
    });
  }
}
