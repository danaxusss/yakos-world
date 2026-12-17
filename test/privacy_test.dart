import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the child-safety rule "no data leaves the device": release builds
/// get no network access, and no package that phones home is added. The
/// privacy policy in docs/privacy/ promises this; change both together.
void main() {
  test('the Android release build asks for no internet permission', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, isNot(contains('android.permission.INTERNET')));
  });

  test('the macOS release build has no network access', () {
    final entitlements = File('macos/Runner/Release.entitlements')
        .readAsStringSync();
    expect(entitlements, isNot(contains('com.apple.security.network')));
  });

  test('no analytics, ads or crash-reporting packages', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    const banned = [
      'firebase',
      'analytics',
      'crashlytics',
      'sentry',
      'admob',
      'ads',
      'amplitude',
      'mixpanel',
      'appsflyer',
      'adjust',
      'facebook',
      'onesignal',
    ];
    final deps = RegExp(
      r'^\s{2}([a-z0-9_]+):',
      multiLine: true,
    ).allMatches(pubspec).map((m) => m.group(1)!);
    for (final dep in deps) {
      final words = dep.split('_');
      for (final word in banned) {
        expect(words, isNot(contains(word)), reason: '$dep looks like $word');
      }
    }
  });

  test('the privacy policy exists in every app language', () {
    for (final lang in ['en', 'ar', 'fr']) {
      expect(File('docs/privacy/$lang.md').existsSync(), isTrue, reason: lang);
    }
  });
}
