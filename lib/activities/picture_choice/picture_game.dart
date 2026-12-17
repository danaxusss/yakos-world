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
    this.nameOf,
    this.nameKey,
  });

  /// Activity id, also used for the saved difficulty.
  final String id;
  final PuzzleMaker makePuzzle;

  final String Function(AppLocalizations l10n, PicturePuzzle puzzle) question;

  /// ARB key of the question; its clip is `ui/<key>.mp3`.
  final String Function(PicturePuzzle puzzle) questionKey;

  /// What toddlers hear when they tap another picture, and its ARB key.
  /// Defaults to the picture's colour.
  final String Function(AppLocalizations l10n, Picture picture)? nameOf;
  final String Function(Picture picture)? nameKey;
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

String shapeName(AppLocalizations l10n, PictureShape shape) => switch (shape) {
  PictureShape.circle => l10n.shapeCircle,
  PictureShape.square => l10n.shapeSquare,
  PictureShape.triangle => l10n.shapeTriangle,
  PictureShape.star => l10n.shapeStar,
  PictureShape.heart => l10n.shapeHeart,
};

PictureShape _shapeOf(PicturePuzzle p) =>
    PictureShape.values.firstWhere((s) => s.name == p.variant);

/// Number Beach: "Find the triangle."
final PictureGame shapeHuntGame = PictureGame(
  id: 'shape_hunt',
  makePuzzle: shapeHuntPuzzle,
  question: (l10n, p) => switch (_shapeOf(p)) {
    PictureShape.circle => l10n.findCircleInstruction,
    PictureShape.square => l10n.findSquareInstruction,
    PictureShape.triangle => l10n.findTriangleInstruction,
    PictureShape.star => l10n.findStarInstruction,
    PictureShape.heart => l10n.findHeartInstruction,
  },
  questionKey: (p) {
    final name = p.variant;
    return 'find${name[0].toUpperCase()}${name.substring(1)}Instruction';
  },
  nameOf: (l10n, picture) => shapeName(l10n, picture.shape),
  nameKey: (picture) {
    final name = picture.shape.name;
    return 'shape${name[0].toUpperCase()}${name.substring(1)}';
  },
);
