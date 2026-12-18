import 'package:flutter/widgets.dart';

import '../app/app_services.dart';

/// True when the platform asks for less motion. Animated widgets then show
/// their final state at once (taps still give feedback).
bool reduceMotionOf(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// True when the device or the parent area asks for high contrast. Effects
/// then use fewer, stronger colours with dark outlines.
bool highContrastOf(BuildContext context) =>
    (MediaQuery.maybeHighContrastOf(context) ?? false) ||
    (AppServices.maybeOf(context)?.settings.parent.highContrast ?? false);
