import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/letter_sounds_pack.dart';
import 'tap_choice_game.dart';

/// Shows a [TapChoiceGame] with one screen-reader button per balloon on top,
/// since Flame components have no semantics of their own. The buttons are
/// invisible and let finger taps through to the game.
class TapChoiceView<T extends ChoiceItem> extends StatelessWidget {
  const TapChoiceView({super.key, required this.game});

  final TapChoiceGame<T> game;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: GameWidget(game: game)),
        ValueListenableBuilder<List<BalloonSlot>>(
          valueListenable: game.slots,
          builder: (context, slots, _) => Stack(
            children: [
              for (final slot in slots)
                Positioned.fromRect(
                  key: ValueKey(slot.id),
                  rect: slot.rect,
                  // Not hit-testable itself: finger taps reach the game.
                  child: Semantics(
                    button: true,
                    label: slot.label,
                    onTap: () => game.tapChoice(slot.id),
                    child: const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
