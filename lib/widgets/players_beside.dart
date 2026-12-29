import 'package:material_ui/material_ui.dart';

import 'screen_fit.dart';

/// On a phone held sideways, shows whose turn it is beside the board, so the
/// board gets the full height. Elsewhere only the board.
class PlayersBeside extends StatelessWidget {
  const PlayersBeside({super.key, required this.players, required this.child});

  final Widget players;
  final Widget child;

  @override
  Widget build(BuildContext context) => isShortScreen(context)
      ? Row(
          children: [
            Center(child: players),
            const SizedBox(width: 8),
            Expanded(child: child),
          ],
        )
      : child;
}
