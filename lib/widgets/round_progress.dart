import 'package:material_ui/material_ui.dart';

import 'motion_prefs.dart';

/// One mark per round, shared by every game: a finished round is the game's
/// icon in full colour and pops in; a round still to play is a small faded
/// ring, so the row never looks full before it is. Every finished round earns
/// a mark: there is no failure state.
class RoundProgress extends StatelessWidget {
  const RoundProgress({
    super.key,
    required this.total,
    required this.done,
    this.icon = Icons.star_rounded,
    this.color = const Color(0xFFD9A441),
    this.size = 40,
  });

  final int total;
  final int done;
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final still = reduceMotionOf(context);
    return ExcludeSemantics(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < total; i++)
            SizedBox.square(
              dimension: size,
              child: Center(
                child: AnimatedSwitcher(
                  duration: still
                      ? Duration.zero
                      : const Duration(milliseconds: 450),
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: CurvedAnimation(
                      parent: animation,
                      curve: Curves.elasticOut,
                    ),
                    child: child,
                  ),
                  child: i < done
                      ? Icon(
                          icon,
                          key: const ValueKey('done'),
                          size: size,
                          color: color,
                          shadows: const [
                            Shadow(color: Color(0x40000000), blurRadius: 3),
                          ],
                        )
                      : Container(
                          key: const ValueKey('todo'),
                          width: size * 0.42,
                          height: size * 0.42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color.withValues(alpha: 0.12),
                            border: Border.all(
                              color: color.withValues(alpha: 0.45),
                              width: 2.5,
                            ),
                          ),
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
