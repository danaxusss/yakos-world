import '../../l10n/generated/app_localizations.dart';
import 'picture.dart';
import 'picture_choice_session.dart';
import 'picture_puzzle.dart';

/// A picture-choice activity: how to make its puzzles and what Yako asks.
/// The screen, session and progress tracking are shared.
class PictureGame {
  const PictureGame({
    required this.id,
    required this.makePuzzle,
    required this.question,
    required this.questionKey,
  });

  /// Activity id, also used for the saved difficulty.
  final String id;
  final PuzzleMaker makePuzzle;

  final String Function(AppLocalizations l10n, PicturePuzzle puzzle) question;

  /// ARB key of the question; its clip is `ui/<key>.mp3`.
  final String Function(PicturePuzzle puzzle) questionKey;
}

String colorName(AppLocalizations l10n, PictureColor color) => switch (color) {
  PictureColor.red => l10n.colorRed,
  PictureColor.blue => l10n.colorBlue,
  PictureColor.yellow => l10n.colorYellow,
  PictureColor.green => l10n.colorGreen,
};

final PictureGame patternsGame = PictureGame(
  id: 'patterns',
  makePuzzle: patternPuzzle,
  question: (l10n, _) => l10n.patternsInstruction,
  questionKey: (_) => 'patternsInstruction',
);

final PictureGame oddOneOutGame = PictureGame(
  id: 'odd_one_out',
  makePuzzle: oddOneOutPuzzle,
  question: (l10n, _) => l10n.oddOneOutInstruction,
  questionKey: (_) => 'oddOneOutInstruction',
);

final PictureGame bigAndSmallGame = PictureGame(
  id: 'big_and_small',
  makePuzzle: sizePuzzle,
  question: (l10n, p) => p.variant == 'smallest'
      ? l10n.sizeSmallestInstruction
      : l10n.sizeBiggestInstruction,
  questionKey: (p) => p.variant == 'smallest'
      ? 'sizeSmallestInstruction'
      : 'sizeBiggestInstruction',
);

/// Number Beach: two groups of starfish, "Which has more / fewer?"
final PictureGame moreOrFewerGame = PictureGame(
  id: 'more_or_fewer',
  makePuzzle: comparePuzzle,
  question: (l10n, p) => p.variant == 'fewer'
      ? l10n.compareFewerInstruction
      : l10n.compareMoreInstruction,
  questionKey: (p) => p.variant == 'fewer'
      ? 'compareFewerInstruction'
      : 'compareMoreInstruction',
);
