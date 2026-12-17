import 'dart:async';

import 'package:yakos_world/world/map_life.dart';

/// Runs before every test file.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // The sea's drifting life never settles, so `pumpAndSettle` would time out.
  // Tests of the map life turn it back on themselves.
  MapLife.ambient = false;
  await testMain();
}
