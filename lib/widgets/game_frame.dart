import 'package:material_ui/material_ui.dart';

import 'friend_game_bar.dart';
import 'screen_fit.dart';

/// The frame of a game: a top bar with the home button, the character and
/// "say it again", and the game below it.
///
/// A phone held sideways has little height, so there the buttons and the
/// character stand at the two sides and the game gets the full height.
class GameFrame extends StatelessWidget {
  /// [topBar] is what a [Row] would hold: the home button, an [Expanded]
  /// with the character, then any other buttons.
  const GameFrame({
    super.key,
    required this.topBar,
    required this.children,
    this.oneSide = false,
    this.sideWidth = 88,
  }) : friendBar = null;

  /// A frame around a [FriendGameBar].
  const GameFrame.friend({
    super.key,
    required FriendGameBar this.friendBar,
    required this.children,
  }) : topBar = const [],
       oneSide = false,
       sideWidth = 88;

  final List<Widget> topBar;
  final FriendGameBar? friendBar;

  /// The game, laid out in a [Column].
  final List<Widget> children;

  /// On a phone, stand every button on one side, for games that need the
  /// width (a xylophone).
  final bool oneSide;

  /// Width of the start side on a phone; more shows a picture there bigger.
  final double sideWidth;

  @override
  Widget build(BuildContext context) {
    final bar = friendBar;
    if (!isShortScreen(context)) {
      return Column(
        children: [
          bar ??
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: topBar,
                ),
              ),
          ...children,
        ],
      );
    }
    final pieces = bar?.pieces(context) ?? topBar;
    final buttons = <Widget>[];
    Widget? character;
    for (final piece in pieces) {
      if (piece is Expanded) {
        character = piece.child;
      } else if (piece is! SizedBox) {
        buttons.add(piece);
      }
    }
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: sideWidth,
            child: Column(
              children: [
                buttons.first,
                Expanded(
                  child: character == null
                      ? const SizedBox.shrink()
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.bottomCenter,
                          child: character,
                        ),
                ),
                if (oneSide) ...buttons.skip(1),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Column(children: children)),
          if (!oneSide) const SizedBox(width: 8),
          if (!oneSide)
            SizedBox(
              width: 88,
              child: Column(
                spacing: 12,
                children: [for (final b in buttons.skip(1)) b],
              ),
            ),
        ],
      ),
    );
  }
}
