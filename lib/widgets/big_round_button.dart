import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../app/theme.dart';
import '../audio/sounds.dart';
import 'micro_motion.dart';

/// Minimum touch target for the youngest children (about 2 cm).
const double minTouchTarget = 72;

/// A large round icon button. Icons, not words: most players cannot read yet.
class BigRoundButton extends StatelessWidget {
  const BigRoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color = YakoColors.sea,
    this.size = 88,
  }) : assert(size >= minTouchTarget);

  final IconData icon;

  /// Spoken by screen readers.
  final String label;
  final VoidCallback onPressed;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Squishy(
        child: SizedBox.square(
          dimension: size,
          child: Material(
            color: color,
            shape: const CircleBorder(),
            elevation: 3,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                AppServices.maybeOf(context)?.sounds.play(Sfx.tap);
                onPressed();
              },
              child: Icon(icon, size: size * 0.5, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
