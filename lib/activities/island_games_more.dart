import 'package:material_ui/material_ui.dart';

import '../characters/cousins.dart';
import '../profiles/age_band.dart';
import '../world/world.dart';
import 'code_breaker/code_breaker_screen.dart';
import 'copy_pattern/copy_pattern.dart';
import 'copy_pattern/copy_pattern_screen.dart';
import 'fair_share/fair_share_screen.dart';
import 'feed_camel/feed_camel_screen.dart';
import 'letter_balloons/letter_balloons_screen.dart';
import 'number_choice/number_choice_screen.dart';
import 'number_choice/number_train.dart';
import 'picture_pick/picture_pick_games.dart';
import 'picture_pick/picture_pick_screen.dart';
import 'positions/positions_screen.dart';
import 'spot_difference/spot_difference_screen.dart';
import 'tictactoe/tictactoe_screen.dart';

// More games for Letter Garden, Number Beach and Logic Forest. Kept here so
// world.dart only needs one line per island.

/// Balloons float up; pop every one with the letter Kiki says.
final ActivityEntry letterBalloons = ActivityEntry(
  id: 'letter_balloons',
  titleKey: 'gamesALetterBalloonsTitle',
  title: (l10n) => l10n.gamesALetterBalloonsTitle,
  picture: Cousin.jasmine.asset('pose_jumping'),
  icon: Icons.bubble_chart_rounded,
  builder: (_) => const LetterBalloonsScreen(),
);

/// A letter is said; pick the picture that starts with it.
final ActivityEntry firstSound = ActivityEntry(
  id: 'first_sound',
  titleKey: 'gamesAFirstSoundTitle',
  title: (l10n) => l10n.gamesAFirstSoundTitle,
  picture: Cousin.fati.asset('learning_listening'),
  icon: Icons.record_voice_over_rounded,
  builder: (_) => PicturePickScreen(game: firstSoundGame),
);

/// Give Jamal the number of dates he asks for.
final ActivityEntry feedJamal = ActivityEntry(
  id: 'feed_camel',
  titleKey: 'gamesAFeedCamelTitle',
  title: (l10n) => l10n.gamesAFeedCamelTitle,
  picture: Cousin.jawhar.asset('learning_counting'),
  icon: Icons.restaurant_rounded,
  builder: (_) => const FeedCamelScreen(),
);

/// Share the dates so every cousin has the same (idea from GCompris "Share
/// pieces of candy", written from scratch).
final ActivityEntry fairShare = ActivityEntry(
  id: 'fair_share',
  titleKey: 'fairShareTitle',
  title: (l10n) => l10n.fairShareTitle,
  picture: Cousin.jasmine.asset('values_sharing_cookies'),
  icon: Icons.balance_rounded,
  minBand: AgeBand.youngLearners,
  builder: (_) => const FairShareScreen(),
);

/// Which number is missing from the train?
final ActivityEntry numberTrain = ActivityEntry(
  id: 'number_train',
  titleKey: 'gamesANumberTrainTitle',
  title: (l10n) => l10n.gamesANumberTrainTitle,
  picture: Cousin.fati.asset('pose_pointing'),
  icon: Icons.train_rounded,
  builder: (_) => NumberChoiceScreen(game: numberTrainGame),
);

/// Match a picture to its shadow.
final ActivityEntry findTheShadow = ActivityEntry(
  id: 'find_shadow',
  titleKey: 'gamesAShadowTitle',
  title: (l10n) => l10n.gamesAShadowTitle,
  picture: Cousin.jawhar.asset('expression_curious'),
  icon: Icons.contrast_rounded,
  builder: (_) => PicturePickScreen(game: shadowGame),
);

/// Remember the pictures; one goes away. Which one?
final ActivityEntry whatsMissing = ActivityEntry(
  id: 'whats_missing',
  titleKey: 'gamesAMissingTitle',
  title: (l10n) => l10n.gamesAMissingTitle,
  picture: Cousin.jasmine.asset('expression_thinking'),
  icon: Icons.visibility_off_rounded,
  builder: (_) => PicturePickScreen(game: missingGame),
);

/// Copy a colour pattern onto an empty grid (idea from GCompris "Rebuild
/// the mosaic", rebuilt from scratch).
final ActivityEntry copyThePattern = ActivityEntry(
  id: 'copy_pattern',
  titleKey: 'copyPatternTitle',
  title: (l10n) => l10n.copyPatternTitle,
  picture: Cousin.jawhar.asset('learning_drawing'),
  icon: Icons.grid_view_rounded,
  minBand: AgeBand.curiousMinds,
  builder: (_) => const CopyPatternScreen(mode: PatternMode.mosaic),
);

/// See a coloured train, then rebuild it from memory (idea from GCompris
/// "Railroad", rebuilt from scratch).
final ActivityEntry trainFromMemory = ActivityEntry(
  id: 'copy_train',
  titleKey: 'copyTrainTitle',
  title: (l10n) => l10n.copyTrainTitle,
  picture: Cousin.fati.asset('expression_curious'),
  icon: Icons.train_rounded,
  minBand: AgeBand.curiousMinds,
  builder: (_) => const CopyPatternScreen(mode: PatternMode.train),
);

/// On, under, in, next to: tap the scene that shows the place word (idea
/// from GCompris "Positions", rebuilt from scratch).
final ActivityEntry whereIsIt = ActivityEntry(
  id: 'places',
  titleKey: 'placesTitle',
  title: (l10n) => l10n.placesTitle,
  picture: Cousin.jasmine.asset('pose_pointing'),
  icon: Icons.place_rounded,
  builder: (_) => const PlacesScreen(),
);

/// Tic-tac-toe against Yako: stars against moons (idea from GCompris
/// "Tic tac toe", rebuilt from scratch).
final ActivityEntry playWithYako = ActivityEntry(
  id: 'tictactoe',
  titleKey: 'tictactoeTitle',
  title: (l10n) => l10n.tictactoeTitle,
  picture: Cousin.fati.asset('pose_high_five'),
  icon: Icons.grid_3x3_rounded,
  minBand: AgeBand.youngLearners,
  builder: (_) => const TicTacToeScreen(),
);

/// Two pictures, a few differences: tap them to circle them. Rounds are
/// generated, so they never run out (classic puzzle, written from scratch).
final ActivityEntry spotTheDifference = ActivityEntry(
  id: 'spot_difference',
  titleKey: 'spotDiffTitle',
  title: (l10n) => l10n.spotDiffTitle,
  picture: Cousin.jasmine.asset('expression_surprised'),
  icon: Icons.compare_rounded,
  minBand: AgeBand.youngLearners,
  builder: (_) => const SpotDifferenceScreen(),
);

/// Crack Yako's colour code with stars and rings (a gentle Mastermind,
/// written from scratch). Each colour has its own shape.
final ActivityEntry colourCode = ActivityEntry(
  id: 'code_breaker',
  titleKey: 'codeTitle',
  title: (l10n) => l10n.codeTitle,
  picture: Cousin.jawhar.asset('expression_thinking'),
  icon: Icons.lock_open_rounded,
  minBand: AgeBand.brightStars,
  builder: (_) => const CodeBreakerScreen(),
);

final List<ActivityEntry> moreLetterGames = [letterBalloons, firstSound];
final List<ActivityEntry> moreNumberGames = [feedJamal, numberTrain, fairShare];
final List<ActivityEntry> moreLogicGames = [
  findTheShadow,
  whatsMissing,
  copyThePattern,
  trainFromMemory,
  whereIsIt,
  playWithYako,
  spotTheDifference,
  colourCode,
];
