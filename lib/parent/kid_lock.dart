import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Kid lock on a computer: the app fills the screen, stays on top and
/// blocks the keys that switch away from it (Windows key, Alt+Tab,
/// Ctrl+Esc, Ctrl+Shift+Esc; on a Mac Cmd+Tab and force quit). On Windows
/// Task Manager is also turned off while the lock is on.
///
/// Only a parent can turn it off (parent area) or close the app from the
/// parent area. Alt+F4 (Cmd+Q on a Mac) still closes the app.
///
/// The native side lives in each desktop runner: windows/runner/kid_lock.cpp,
/// macos/Runner/MainFlutterWindow.swift and linux/runner/kid_lock.cc.
class KidLock {
  KidLock({MethodChannel? channel, bool? supported})
    : _channel = channel ?? const MethodChannel(channelName),
      supported = supported ?? isDesktop;

  static const String channelName = 'yakos_world/kid_lock';

  /// The lock used by the app.
  static final KidLock instance = KidLock();

  /// Whether this device is a computer (not a phone, tablet or browser).
  static bool get isDesktop =>
      !kIsWeb &&
      const {
        TargetPlatform.windows,
        TargetPlatform.macOS,
        TargetPlatform.linux,
      }.contains(defaultTargetPlatform);

  final MethodChannel _channel;

  /// Whether the lock exists on this device. When false every call does
  /// nothing.
  final bool supported;

  /// Turns the lock on or off.
  Future<void> setLocked(bool locked) async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>('setLocked', locked);
    } on MissingPluginException {
      // An older runner without the lock: nothing to do.
    } on PlatformException {
      // The lock is a safety extra; the app keeps working without it.
    }
  }

  /// Closes the app. Only reachable from the parent area.
  Future<void> quit() async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>('quit');
    } on MissingPluginException {
      await SystemNavigator.pop();
    } on PlatformException {
      await SystemNavigator.pop();
    }
  }
}
