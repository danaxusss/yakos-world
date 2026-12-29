import 'package:material_ui/material_ui.dart';

import '../characters/cousins.dart';
import '../profiles/age_band.dart';
import '../widgets/yako_image.dart';
import '../world/world.dart';

import 'balance/balance_screen.dart';
import 'build_word/build_word_screen.dart';
import 'code_breaker/code_breaker_screen.dart';
import 'connect_dots/connect_dots_screen.dart';
import 'copy_pattern/copy_pattern.dart';
import 'copy_pattern/copy_pattern_screen.dart';
import 'dots/dots_screen.dart';
import 'drag_match/letter_match_screen.dart';
import 'fair_share/fair_share_screen.dart';
import 'feed_camel/feed_camel_screen.dart';
import 'four_in_a_row/four_in_a_row_screen.dart';
import 'letter_balloons/letter_balloons_screen.dart';
import 'number_choice/number_choice_screen.dart';
import 'number_choice/number_train.dart';
import 'picture_pick/picture_pick_games.dart';
import 'picture_pick/picture_pick_screen.dart';
import 'positions/positions_screen.dart';
import 'rhyme_pairs/rhyme_pairs_screen.dart';
import 'sort/picture_sort_screen.dart';
import 'spell_it/spell_it_screen.dart';
import 'spot_difference/spot_difference_screen.dart';
import 'tictactoe/tictactoe_screen.dart';
import 'tower/tower_screen.dart';
import 'traffic_jam/traffic_jam_screen.dart';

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

/// Four in a row against Yako on a 6x5 board (classic game, rebuilt from
/// scratch in the look of "Play with Yako").
final ActivityEntry fourInARow = ActivityEntry(
  id: 'four_in_a_row',
  titleKey: 'fourInARowTitle',
  title: (l10n) => l10n.fourInARowTitle,
  picture: Cousin.jawhar.asset('expression_thinking'),
  icon: Icons.view_column_rounded,
  minBand: AgeBand.youngLearners,
  builder: (_) => const FourInARowScreen(),
);

/// Slide cars and trucks to free the red car (classic sliding-block
/// puzzle; levels and code are our own).
final ActivityEntry trafficJam = ActivityEntry(
  id: 'traffic_jam',
  titleKey: 'trafficJamTitle',
  title: (l10n) => l10n.trafficJamTitle,
  picture: Cousin.jasmine.asset('expression_curious'),
  icon: Icons.directions_car_rounded,
  minBand: AgeBand.brightStars,
  builder: (_) => const TrafficJamScreen(),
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

/// Tap 1, 2, 3… in order to draw a hidden picture (idea from GCompris
/// "Click on the dots", rebuilt from scratch). Pictures are JSON content.
final ActivityEntry connectTheDots = ActivityEntry(
  id: 'connect_dots',
  titleKey: 'connectDotsTitle',
  title: (l10n) => l10n.connectDotsTitle,
  picture: Cousin.jawhar.asset('learning_drawing'),
  icon: Icons.timeline_rounded,
  minBand: AgeBand.curiousMinds,
  builder: (_) => const ConnectDotsScreen(),
);

/// Move coloured discs between three pegs: copy a small tower (3–6) or
/// move a whole tower to the star peg (6–8). Idea from the Tower of Hanoi
/// and GCompris "Simplified Tower of Hanoi", rebuilt from scratch.
final ActivityEntry stackTheTower = ActivityEntry(
  id: 'tower',
  titleKey: 'towerTitle',
  title: (l10n) => l10n.towerTitle,
  picture: Cousin.fati.asset('expression_thinking'),
  icon: Icons.stacked_bar_chart_rounded,
  minBand: AgeBand.curiousMinds,
  builder: (_) => const TowerScreen(),
);

/// Put weights on a scale until it is level with the basket (idea from
/// GCompris "Balance the scales", rebuilt from scratch).
final ActivityEntry balanceTheScale = ActivityEntry(
  id: 'balance',
  titleKey: 'balanceTitle',
  title: (l10n) => l10n.balanceTitle,
  picture: Cousin.jasmine.asset('learning_counting'),
  icon: Icons.scale_rounded,
  minBand: AgeBand.youngLearners,
  builder: (_) => const BalanceScreen(),
);

/// Tifinagh, the Amazigh alphabet taught in Moroccan schools (IRCAM):
/// drag each letter to the letter of the app's language that sounds the same.
/// Shown with Noto Sans Tifinagh (OFL).
final ActivityEntry tifinaghLetters = ActivityEntry(
  id: 'tifinagh',
  titleKey: 'tifinaghTitle',
  title: (l10n) => l10n.tifinaghTitle,
  picture: Cousin.jasmine.asset('learning_reading'),
  icon: Icons.translate_rounded,
  minBand: AgeBand.curiousMinds,
  builder: (_) => LetterMatchScreen(
    folder: 'tifinagh',
    instructionKey: 'tifinaghInstruction',
    instruction: (l10n) => l10n.tifinaghInstruction,
  ),
);

/// Tap two pictures whose English words rhyme, like cat and hat.
final ActivityEntry rhymePairs = ActivityEntry(
  id: 'rhyme_pairs',
  titleKey: 'rhymePairsTitle',
  title: (l10n) => l10n.rhymePairsTitle,
  picture: Cousin.fati.asset('learning_listening'),
  icon: Icons.hearing_rounded,
  languages: const {'en'},
  minBand: AgeBand.youngLearners,
  builder: (_) => const RhymePairsScreen(),
);

/// Join Arabic letters, right to left, into the word of a picture: the tiles
/// take their joined shapes as they meet (بـ + ـا + ب = باب).
final ActivityEntry buildTheWord = ActivityEntry(
  id: 'build_word',
  titleKey: 'buildWordTitle',
  title: (l10n) => l10n.buildWordTitle,
  picture: Cousin.jawhar.asset('learning_reading'),
  icon: Icons.join_inner_rounded,
  languages: const {'ar'},
  minBand: AgeBand.youngLearners,
  builder: (_) => const BuildWordScreen(),
);

/// Put one, two or three dots above or below a bare letter to make the
/// letter Kiki asks for: ب ت ث, ج خ... Arabic only.
final ActivityEntry dotsGame = ActivityEntry(
  id: 'dots',
  titleKey: 'dotsGameTitle',
  title: (l10n) => l10n.dotsGameTitle,
  picture: Cousin.fati.asset('learning_drawing'),
  icon: Icons.more_horiz_rounded,
  languages: const {'ar'},
  minBand: AgeBand.curiousMinds,
  maxBand: AgeBand.youngLearners,
  builder: (_) => const DotsScreen(),
);

/// Sort words by how their الـ sounds: silent lam with the sun (الشمس),
/// heard lam with the moon (القمر).
final ActivityEntry sunMoonLetters = ActivityEntry(
  id: 'sun_moon',
  minBand: AgeBand.brightStars,
  titleKey: 'sunMoonTitle',
  title: (l10n) => l10n.sunMoonTitle,
  picture: YakoPose.listening.assetPath,
  icon: Icons.wb_sunny_rounded,
  languages: const {'ar'},
  builder: (_) => PictureSortScreen(
    assetPath: 'assets/content/sun_moon/ar.json',
    instructionKey: 'sunMoonInstruction',
    instruction: (l10n) => l10n.sunMoonInstruction,
    hintKey: 'sunMoonHint',
    hint: (l10n) => l10n.sunMoonHint,
    size: (baskets: 2, things: 6, rounds: 3),
    progressIcon: Icons.star_rounded,
    color: const Color(0xFF2B7A9B),
  ),
);

/// See a picture, hear its word and put the letters in order. English only.
final ActivityEntry spellIt = ActivityEntry(
  id: 'spell_it',
  titleKey: 'spellItTitle',
  title: (l10n) => l10n.spellItTitle,
  picture: Cousin.jasmine.asset('expression_thinking'),
  icon: Icons.spellcheck_rounded,
  languages: const {'en'},
  minBand: AgeBand.youngLearners,
  builder: (_) => const SpellItScreen(),
);

final List<ActivityEntry> moreLetterGames = [
  buildTheWord,
  letterBalloons,
  firstSound,
  rhymePairs,
  spellIt,
  tifinaghLetters,
  dotsGame,
  sunMoonLetters,
];
final List<ActivityEntry> moreNumberGames = [
  feedJamal,
  numberTrain,
  fairShare,
  balanceTheScale,
  connectTheDots,
];
final List<ActivityEntry> moreLogicGames = [
  findTheShadow,
  whatsMissing,
  copyThePattern,
  trainFromMemory,
  whereIsIt,
  playWithYako,
  stackTheTower,
  spotTheDifference,
  colourCode,
  fourInARow,
  trafficJam,
];
