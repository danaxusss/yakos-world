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
    this.picture,
  }) : assert(size >= minTouchTarget);

  /// Shown when there is no [picture], or if it is missing.
  final IconData icon;

  /// An illustration shown instead of [icon], such as a sponge.
  final String? picture;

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
              child: _face(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _face() {
    final iconView = Icon(icon, size: size * 0.5, color: Colors.white);
    final path = picture;
    if (path == null) return iconView;
    return Padding(
      padding: EdgeInsets.all(size * 0.16),
      child: Image.asset(
        path,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => Center(child: iconView),
      ),
    );
  }
}
