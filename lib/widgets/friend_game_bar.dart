import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../app/theme.dart';
import '../characters/friends.dart';
import '../l10n/generated/app_localizations.dart';
import 'big_round_button.dart';
import 'game_frame.dart';
import 'screen_fit.dart';

/// How the island friend reacts during a game. Bump [count] to replay the
/// same motion (for example two right answers in a row).
@immutable
class FriendReaction {
  const FriendReaction(this.motion, this.count);

  static const FriendReaction hello = FriendReaction(YakoMotion.wave, 0);

  final YakoMotion motion;
  final int count;

  FriendReaction next(YakoMotion motion) => FriendReaction(motion, count + 1);
}

/// Top bar of a game: home, the island friend reacting to every answer, and
/// "say it again".
class FriendGameBar extends StatelessWidget {
  const FriendGameBar({
    super.key,
    required this.friend,
    required this.reaction,
    this.onRepeat,
    this.friendHeight = 120,
  });

  final Friend friend;
  final FriendReaction reaction;

  /// Says the instruction again; hidden when null (e.g. while celebrating).
  final VoidCallback? onRepeat;
  final double friendHeight;

  /// The friend's height on a short screen: no taller than the buttons, so
  /// the game keeps the room.
  static const double shortFriendHeight = 88;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: pieces(context),
    ),
  );

  /// The home button, the friend and "say it again", for [GameFrame] to
  /// place where the screen has room.
  List<Widget> pieces(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repeat = onRepeat;
    final height = isShortScreen(context)
        ? (friendHeight < shortFriendHeight ? friendHeight : shortFriendHeight)
        : friendHeight;
    return [
      BigRoundButton(
        icon: Icons.home_rounded,
        label: l10n.homeButton,
        color: YakoColors.olive,
        onPressed: () {
          AppServices.of(context).voice.stop();
          Navigator.of(context).pop();
        },
      ),
      Expanded(
        child: Center(
          child: FriendView(
            friend,
            // A new key replays the motion from the start.
            key: ValueKey(reaction.count),
            motion: reaction.motion,
            height: height,
          ),
        ),
      ),
      if (repeat != null)
        BigRoundButton(
          icon: Icons.volume_up_rounded,
          label: l10n.repeatButton,
          color: YakoColors.terracotta,
          onPressed: repeat,
        )
      else
        const SizedBox(width: 88),
    ];
  }
}

/// One star per round: every finished round earns a star, no failure state.
class RoundStars extends StatelessWidget {
  const RoundStars({super.key, required this.total, required this.earned});

  final int total;
  final int earned;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < total; i++)
            AnimatedScale(
              scale: i < earned ? 1.2 : 1,
              duration: const Duration(milliseconds: 300),
              child: Icon(
                i < earned ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 40,
                color: const Color(0xFFD9A441),
              ),
            ),
        ],
      ),
    );
  }
}

/// The "play again" button shown after the last round.
class PlayAgainButton extends StatelessWidget {
  const PlayAgainButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: BigRoundButton(
      icon: Icons.replay_rounded,
      label: AppLocalizations.of(context).playAgainButton,
      size: 140,
      onPressed: onPressed,
    ),
  );
}
