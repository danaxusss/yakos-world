import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
  ];

  /// App name shown in the window title and app switcher.
  ///
  /// In en, this message translates to:
  /// **'Yako\'s World'**
  String get appTitle;

  /// Spoken by Yako when the home screen opens.
  ///
  /// In en, this message translates to:
  /// **'Hello! I\'m Yako. Let\'s play!'**
  String get homeGreeting;

  /// Name of the letter sounds activity, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Letter sounds'**
  String get letterSoundsTitle;

  /// Spoken instruction. {sound} is the letter sound, for example 'sss'.
  ///
  /// In en, this message translates to:
  /// **'Find the letter that says {sound}.'**
  String letterSoundsInstruction(String sound);

  /// Gentle hint after a wrong tap. Never says 'wrong'.
  ///
  /// In en, this message translates to:
  /// **'Listen again: {sound}.'**
  String tryAgainHint(String sound);

  /// Praise after a correct answer.
  ///
  /// In en, this message translates to:
  /// **'Great job!'**
  String get praiseGreat;

  /// Praise after a correct answer.
  ///
  /// In en, this message translates to:
  /// **'Well done!'**
  String get praiseWellDone;

  /// Praise after a correct answer.
  ///
  /// In en, this message translates to:
  /// **'You found it!'**
  String get praiseYouFoundIt;

  /// Spoken after a correct answer, e.g. 's as in sun'.
  ///
  /// In en, this message translates to:
  /// **'{letter} as in {word}'**
  String letterSaysWord(String letter, String word);

  /// Name of the traffic jam puzzle on Logic Forest (slide cars to free the red car).
  ///
  /// In en, this message translates to:
  /// **'Traffic jam'**
  String get trafficJamTitle;

  /// Spoken instruction of the traffic jam puzzle.
  ///
  /// In en, this message translates to:
  /// **'Slide the cars and trucks to let the red car out!'**
  String get trafficJamInstruction;

  /// Spoken on the traffic jam puzzle list.
  ///
  /// In en, this message translates to:
  /// **'Pick a puzzle!'**
  String get trafficJamPickLevel;

  /// Said when a child taps a puzzle that is not open yet.
  ///
  /// In en, this message translates to:
  /// **'Solve the puzzle before this one first.'**
  String get trafficJamLocked;

  /// Said when the red car leaves the board.
  ///
  /// In en, this message translates to:
  /// **'The red car is out! Well done!'**
  String get trafficJamSolved;

  /// Screen-reader label of a puzzle button on the traffic jam list.
  ///
  /// In en, this message translates to:
  /// **'Puzzle {number}'**
  String trafficJamLevel(int number);

  /// Screen-reader label of the undo button in traffic jam.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get trafficJamUndo;

  /// Screen-reader label of the start-again button in traffic jam.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get trafficJamRestart;

  /// Screen-reader label of the hint button: it shows the next move.
  ///
  /// In en, this message translates to:
  /// **'Show me a move'**
  String get trafficJamHint;

  /// Screen-reader label of the button back to the puzzle list.
  ///
  /// In en, this message translates to:
  /// **'All puzzles'**
  String get trafficJamLevels;

  /// Screen-reader label of the next-puzzle button.
  ///
  /// In en, this message translates to:
  /// **'Next puzzle'**
  String get trafficJamNext;

  /// Name of the four-in-a-row game against Yako on Logic Forest.
  ///
  /// In en, this message translates to:
  /// **'Four in a row'**
  String get fourInARowTitle;

  /// Spoken instruction of four in a row: the child drops stars, Yako drops moons.
  ///
  /// In en, this message translates to:
  /// **'You are the star, Yako is the moon. Tap a column to drop a disc. Make four in a row!'**
  String get fourInARowInstruction;

  /// Said when the child makes four in a row.
  ///
  /// In en, this message translates to:
  /// **'Four stars in a row! You win!'**
  String get fourInARowYouWin;

  /// Friendly line after a draw or a Yako win in four in a row; a new board follows. Never a failure message.
  ///
  /// In en, this message translates to:
  /// **'Good game! Let\'s play again!'**
  String get fourInARowGoodGame;

  /// Screen-reader label of a column button in four in a row.
  ///
  /// In en, this message translates to:
  /// **'Column {number}'**
  String fourInARowColumn(int number);

  /// Logic Forest game title.
  ///
  /// In en, this message translates to:
  /// **'Spot the difference'**
  String get spotDiffTitle;

  /// Spot the difference: spoken instruction.
  ///
  /// In en, this message translates to:
  /// **'The two pictures are almost the same. Tap what is different!'**
  String get spotDiffInstruction;

  /// Spot the difference: one difference found.
  ///
  /// In en, this message translates to:
  /// **'Well spotted!'**
  String get spotDiffFound;

  /// Spot the difference: all differences of a round found.
  ///
  /// In en, this message translates to:
  /// **'You found every difference!'**
  String get spotDiffAllFound;

  /// Spot the difference: screen-reader label of the first grid.
  ///
  /// In en, this message translates to:
  /// **'First picture'**
  String get spotDiffFirstGrid;

  /// Spot the difference: screen-reader label of the second grid.
  ///
  /// In en, this message translates to:
  /// **'Second picture'**
  String get spotDiffSecondGrid;

  /// Spot the difference: screen-reader label of a grid cell.
  ///
  /// In en, this message translates to:
  /// **'Look here'**
  String get spotDiffCell;

  /// Logic Forest game title (a gentle Mastermind).
  ///
  /// In en, this message translates to:
  /// **'Colour code'**
  String get codeTitle;

  /// Colour code: spoken instruction.
  ///
  /// In en, this message translates to:
  /// **'Yako hid a secret colour code. Pick a colour for each place, then press the tick. A star means right colour, right place. A circle means right colour, wrong place.'**
  String get codeInstruction;

  /// Colour code: after a guess that is not the code yet.
  ///
  /// In en, this message translates to:
  /// **'Look at the stars and circles, and try again!'**
  String get codeKeepGoing;

  /// Colour code: a hint after five tries.
  ///
  /// In en, this message translates to:
  /// **'Here is a clue! One colour is already in its place.'**
  String get codeHint;

  /// Colour code: the code is found.
  ///
  /// In en, this message translates to:
  /// **'You cracked the code!'**
  String get codeSolved;

  /// Colour code: label of the tick button.
  ///
  /// In en, this message translates to:
  /// **'Check my code'**
  String get codeCheck;

  /// Colour code: screen-reader label of an empty slot.
  ///
  /// In en, this message translates to:
  /// **'Empty place'**
  String get codeEmptySlot;

  /// Colour code: what a star means.
  ///
  /// In en, this message translates to:
  /// **'Right colour, right place'**
  String get codeStar;

  /// Colour code: what a circle means.
  ///
  /// In en, this message translates to:
  /// **'Right colour, wrong place'**
  String get codeCircle;

  /// Number Beach game: tap numbered dots in order to draw a hidden picture.
  ///
  /// In en, this message translates to:
  /// **'Connect the dots'**
  String get connectDotsTitle;

  /// Connect the dots, spoken instruction.
  ///
  /// In en, this message translates to:
  /// **'Tap the dots in order: one, two, three… What will you draw?'**
  String get connectDotsInstruction;

  /// Screen-reader label of a numbered dot.
  ///
  /// In en, this message translates to:
  /// **'Dot {number}'**
  String connectDotsDot(String number);

  /// Logic Forest game: move coloured discs between three pegs (Tower of Hanoi).
  ///
  /// In en, this message translates to:
  /// **'Stack the tower'**
  String get towerTitle;

  /// Stack the tower, ages 3-6: copy the small tower picture.
  ///
  /// In en, this message translates to:
  /// **'Move the discs so the pegs look like the little picture.'**
  String get towerCopyInstruction;

  /// Stack the tower, ages 6-8: classic Tower of Hanoi.
  ///
  /// In en, this message translates to:
  /// **'Move the whole tower to the peg with the star. One disc at a time, and never a big disc on a small one.'**
  String get towerMoveInstruction;

  /// Gentle hint when a big disc is put on a smaller one. Never a failure.
  ///
  /// In en, this message translates to:
  /// **'Oops! A big disc can\'t go on a small one.'**
  String get towerTooBig;

  /// Praise when the pegs match the target.
  ///
  /// In en, this message translates to:
  /// **'You did it! Just like the picture!'**
  String get towerBuilt;

  /// Screen-reader label of a peg.
  ///
  /// In en, this message translates to:
  /// **'Peg {number}'**
  String towerPeg(String number);

  /// Screen-reader label of the small target picture.
  ///
  /// In en, this message translates to:
  /// **'The tower to build'**
  String get towerGoal;

  /// Noor Garden activity title: Asmaa Allah al-Husna (a few names, discover mode).
  ///
  /// In en, this message translates to:
  /// **'The beautiful names of Allah'**
  String get noorNamesTitle;

  /// Spoken instruction of the beautiful names discover game.
  ///
  /// In en, this message translates to:
  /// **'Tap each gift to discover a beautiful name of Allah!'**
  String get noorNamesInstruction;

  /// Said when every name in the beautiful names game is discovered.
  ///
  /// In en, this message translates to:
  /// **'Well done! You found every beautiful name.'**
  String get noorNamesDone;

  /// Letter Garden, Arabic only: join letters into the word of a picture (tile title).
  ///
  /// In en, this message translates to:
  /// **'Build the word'**
  String get buildWordTitle;

  /// Spoken when a word starts; the word itself is said right after.
  ///
  /// In en, this message translates to:
  /// **'Join the letters to build the word.'**
  String get buildWordInstruction;

  /// Accessibility label of the area where letters join.
  ///
  /// In en, this message translates to:
  /// **'Drop the letter here'**
  String get buildWordDrop;

  /// Activity title: the Amazigh (Tifinagh, IRCAM) letters taught in Moroccan schools.
  ///
  /// In en, this message translates to:
  /// **'Tifinagh letters'**
  String get tifinaghTitle;

  /// Spoken instruction of the Tifinagh letter match (ages 3+).
  ///
  /// In en, this message translates to:
  /// **'Drag each Tifinagh letter to the letter that sounds the same.'**
  String get tifinaghInstruction;

  /// Music Studio: read-along nursery rhymes (tile title).
  ///
  /// In en, this message translates to:
  /// **'Rhymes'**
  String get rhymesTitle;

  /// Rhymes: spoken when the rhyme cards are shown.
  ///
  /// In en, this message translates to:
  /// **'Pick a rhyme, and we\'ll read it together!'**
  String get rhymesPick;

  /// Rhymes: spoken after the last line of a rhyme.
  ///
  /// In en, this message translates to:
  /// **'Lovely! Tap a line to hear it again.'**
  String get rhymesTapLine;

  /// Story Tree activity: a shelf of openly licensed picture books.
  ///
  /// In en, this message translates to:
  /// **'Picture books'**
  String get booksTitle;

  /// Spoken on the picture-book shelf.
  ///
  /// In en, this message translates to:
  /// **'Pick a book!'**
  String get booksPick;

  /// Credit line on a picture book's last page.
  ///
  /// In en, this message translates to:
  /// **'Written by {names}'**
  String bookWrittenBy(String names);

  /// Credit line on a picture book's last page.
  ///
  /// In en, this message translates to:
  /// **'Pictures by {names}'**
  String bookIllustratedBy(String names);

  /// Credit line on a picture book's last page.
  ///
  /// In en, this message translates to:
  /// **'Translated by {names}'**
  String bookTranslatedBy(String names);

  /// Publisher and licence on a picture book's last page.
  ///
  /// In en, this message translates to:
  /// **'{publisher}. Licence: {licence}'**
  String bookLicence(String publisher, String licence);

  /// Letter match, Arabic boards of medial letter forms (e.g. ب to ـبـ).
  ///
  /// In en, this message translates to:
  /// **'Drag each letter to its shape in the middle of a word.'**
  String get letterMatchMedialInstruction;

  /// Letter match, Arabic boards of final letter forms (e.g. ب to ـب).
  ///
  /// In en, this message translates to:
  /// **'Drag each letter to its shape at the end of a word.'**
  String get letterMatchFinalInstruction;

  /// Noor Garden activity: the five pillars of Islam.
  ///
  /// In en, this message translates to:
  /// **'Five pillars'**
  String get noorPillarsTitle;

  /// Spoken instruction of the five pillars game.
  ///
  /// In en, this message translates to:
  /// **'Listen to Yako and tap the right pillar of Islam.'**
  String get noorPillarsInstruction;

  /// Noor Garden activity: Ramadan and Eid traditions.
  ///
  /// In en, this message translates to:
  /// **'Ramadan and Eid'**
  String get noorRamadanTitle;

  /// Spoken instruction of the Ramadan and Eid game.
  ///
  /// In en, this message translates to:
  /// **'Ramadan is here! Listen to Yako and tap the right picture.'**
  String get noorRamadanInstruction;

  /// Noor Garden activity: discover the blessings Allah created.
  ///
  /// In en, this message translates to:
  /// **'Allah\'s creation'**
  String get noorCreationTitle;

  /// Spoken instruction of the Allah's creation game.
  ///
  /// In en, this message translates to:
  /// **'Tap each gift to discover what Allah created!'**
  String get noorCreationInstruction;

  /// Said when every picture of Allah's creation is discovered.
  ///
  /// In en, this message translates to:
  /// **'You found them all! Alhamdulillah for all these blessings!'**
  String get noorCreationDone;

  /// Screen-reader label of the row of stars in a discover game.
  ///
  /// In en, this message translates to:
  /// **'{found} of {total} found'**
  String noorFoundCount(int found, int total);

  /// Title of the Values House activity where the child names Yako's feeling.
  ///
  /// In en, this message translates to:
  /// **'How does Yako feel?'**
  String get valuesFeelingsTitle;

  /// Spoken question when Yako's face is shown and the child picks the feeling.
  ///
  /// In en, this message translates to:
  /// **'Look at Yako. How does he feel?'**
  String get valuesFeelingsQuestion;

  /// Spoken after the child picks the right feeling.
  ///
  /// In en, this message translates to:
  /// **'Yes! You know how Yako feels.'**
  String get valuesFeelingsPraise;

  /// Title of the Values House activity about polite words (please, thank you, sorry...).
  ///
  /// In en, this message translates to:
  /// **'Magic words'**
  String get valuesMannersTitle;

  /// Spoken question of the magic words activity when a scene has no story of its own.
  ///
  /// In en, this message translates to:
  /// **'What do you say?'**
  String get valuesMannersQuestion;

  /// Spoken after the child picks the right polite word.
  ///
  /// In en, this message translates to:
  /// **'Yes! What lovely manners!'**
  String get valuesMannersPraise;

  /// Gentle spoken hint after another answer in a Values House activity. Never a failure.
  ///
  /// In en, this message translates to:
  /// **'Hmm, let\'s look again.'**
  String get valuesLookAgain;

  /// Title of the Values House activity where the child puts the steps of a helpful routine in order.
  ///
  /// In en, this message translates to:
  /// **'Helping hands'**
  String get valuesHelpingTitle;

  /// Spoken instruction: put the steps of tidying the toys in order.
  ///
  /// In en, this message translates to:
  /// **'Let\'s tidy up the toys! What comes first?'**
  String get valuesHelpingToysInstruction;

  /// Spoken instruction: put the steps of setting the table in order.
  ///
  /// In en, this message translates to:
  /// **'Let\'s set the table for the family! What comes first?'**
  String get valuesHelpingTableInstruction;

  /// Spoken instruction: put the steps of watering a plant in order.
  ///
  /// In en, this message translates to:
  /// **'Let\'s water the plant! What comes first?'**
  String get valuesHelpingPlantInstruction;

  /// Spoken instruction: put the steps of sharing a snack in order.
  ///
  /// In en, this message translates to:
  /// **'Let\'s share a snack with a friend! What comes first?'**
  String get valuesHelpingShareInstruction;

  /// Title of the Discovery Zoo game where a baby animal finds its mother or an animal finds its home.
  ///
  /// In en, this message translates to:
  /// **'Baby animals'**
  String get babyAnimalsTitle;

  /// Spoken instruction: find the baby animal's mother. {baby} is the baby with its article, e.g. 'the kitten'.
  ///
  /// In en, this message translates to:
  /// **'{baby} is looking for its mummy. Where is she?'**
  String babyAnimalsMother(String baby);

  /// Spoken instruction: find where the animal lives. {animal} has its article, e.g. 'the bee'.
  ///
  /// In en, this message translates to:
  /// **'Where does {animal} live?'**
  String babyAnimalsHome(String animal);

  /// Title of the Logic Forest game where things are sorted into two baskets.
  ///
  /// In en, this message translates to:
  /// **'Sort it'**
  String get sortItTitle;

  /// Spoken instruction of Sort it when sorting by colour.
  ///
  /// In en, this message translates to:
  /// **'Put each one in the basket with the same colour!'**
  String get sortItByColor;

  /// Spoken instruction of Sort it when sorting by shape.
  ///
  /// In en, this message translates to:
  /// **'Put each one in the basket with the same shape!'**
  String get sortItByShape;

  /// Screen-reader label of a basket in Sort it; {name} is a colour or shape name.
  ///
  /// In en, this message translates to:
  /// **'{name} basket'**
  String sortItBasket(String name);

  /// Title of the Art Corner colouring pages.
  ///
  /// In en, this message translates to:
  /// **'Colouring'**
  String get colouringTitle;

  /// Spoken instruction of the colouring pages.
  ///
  /// In en, this message translates to:
  /// **'Pick a colour, then tap the picture to colour it in!'**
  String get colouringInstruction;

  /// Spoken when the child opens the picture chooser of the colouring book; also the label of the button that opens it.
  ///
  /// In en, this message translates to:
  /// **'Choose a picture!'**
  String get colouringPick;

  /// Button that shows the next colouring page.
  ///
  /// In en, this message translates to:
  /// **'Next picture'**
  String get colouringNext;

  /// Screen-reader label of one picture in the colouring chooser.
  ///
  /// In en, this message translates to:
  /// **'Picture {number}'**
  String colouringPictureNumber(int number);

  /// Screen-reader label of the colouring page.
  ///
  /// In en, this message translates to:
  /// **'Picture to colour'**
  String get colouringPicture;

  /// Name of the subtraction game on Number Beach.
  ///
  /// In en, this message translates to:
  /// **'Take away'**
  String get subtractTitle;

  /// Spoken question of the subtraction game: some shells roll away and the child counts the ones left.
  ///
  /// In en, this message translates to:
  /// **'Some shells rolled away. How many are left?'**
  String get subtractInstruction;

  /// Spoken after the right difference is picked, e.g. 5 take away 2 leaves 3.
  ///
  /// In en, this message translates to:
  /// **'{total} take away {taken} leaves {left}!'**
  String differenceAnswer(int total, int taken, int left);

  /// Name of the clock-reading game on Number Beach.
  ///
  /// In en, this message translates to:
  /// **'What time is it?'**
  String get clockTitle;

  /// Spoken question of the clock game.
  ///
  /// In en, this message translates to:
  /// **'Look at the clock. What time is it?'**
  String get clockInstruction;

  /// Spoken after the right o'clock time is picked, e.g. It's 3 o'clock.
  ///
  /// In en, this message translates to:
  /// **'It\'s {hour} o\'clock!'**
  String clockOClock(String hour);

  /// Spoken after the right half-past time is picked, e.g. It's half past 3.
  ///
  /// In en, this message translates to:
  /// **'It\'s half past {hour}!'**
  String clockHalfPast(String hour);

  /// Name of the money game on Number Beach, with Moroccan dirham coins.
  ///
  /// In en, this message translates to:
  /// **'Dirham shop'**
  String get dirhamTitle;

  /// Spoken question of the dirham game: the child adds up the coins.
  ///
  /// In en, this message translates to:
  /// **'How many dirhams are there?'**
  String get dirhamInstruction;

  /// Spoken after the right amount of dirhams is picked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One dirham!} other{{count} dirhams!}}'**
  String dirhamCount(int count);

  /// Short currency label painted on each dirham coin, under its value.
  ///
  /// In en, this message translates to:
  /// **'DH'**
  String get dirhamSymbol;

  /// Button and title of the child's sticker book.
  ///
  /// In en, this message translates to:
  /// **'My stickers'**
  String get stickerBookTitle;

  /// Spoken when the sticker book opens.
  ///
  /// In en, this message translates to:
  /// **'Here are your stickers! Finish a game to win a new one.'**
  String get stickerBookIntro;

  /// Name of Kiki the parrot, Yako's friend on Letter Island.
  ///
  /// In en, this message translates to:
  /// **'Kiki'**
  String get friendKiki;

  /// Kiki greets the child on Letter Island.
  ///
  /// In en, this message translates to:
  /// **'Hello! I\'m Kiki the parrot. I repeat every sound. Let\'s play with letters!'**
  String get friendKikiHello;

  /// Name of Jamal the camel, Yako's friend on Number Beach.
  ///
  /// In en, this message translates to:
  /// **'Jamal'**
  String get friendJamal;

  /// Jamal greets the child on Number Beach.
  ///
  /// In en, this message translates to:
  /// **'Salam! I\'m Jamal the camel. Let\'s count together!'**
  String get friendJamalHello;

  /// Name of Qonfod the hedgehog, Yako's friend in Logic Forest.
  ///
  /// In en, this message translates to:
  /// **'Qonfod'**
  String get friendQonfod;

  /// Qonfod greets the child in Logic Forest.
  ///
  /// In en, this message translates to:
  /// **'Hi! I\'m Qonfod the hedgehog. I love puzzles!'**
  String get friendQonfodHello;

  /// Name of Bip the robot, Yako's friend in Robot Workshop.
  ///
  /// In en, this message translates to:
  /// **'Bip'**
  String get friendBip;

  /// Bip greets the child in Robot Workshop.
  ///
  /// In en, this message translates to:
  /// **'Beep beep! I\'m Bip. Tell me where to go!'**
  String get friendBipHello;

  /// Name of Bellarej the stork, Yako's friend in Discovery Zoo.
  ///
  /// In en, this message translates to:
  /// **'Bellarej'**
  String get friendBellarej;

  /// Bellarej greets the child in Discovery Zoo.
  ///
  /// In en, this message translates to:
  /// **'Hello! I\'m Bellarej the stork. Come and meet the animals!'**
  String get friendBellarejHello;

  /// Name of Mimi the cat, Yako's friend in Music Studio.
  ///
  /// In en, this message translates to:
  /// **'Mimi'**
  String get friendMimi;

  /// Mimi greets the child in Music Studio.
  ///
  /// In en, this message translates to:
  /// **'Meow! I\'m Mimi. Let\'s make music!'**
  String get friendMimiHello;

  /// Name of Tala the chameleon, Yako's friend in Art Corner.
  ///
  /// In en, this message translates to:
  /// **'Tala'**
  String get friendTala;

  /// Tala greets the child in Art Corner.
  ///
  /// In en, this message translates to:
  /// **'Hi! I\'m Tala the chameleon. Tap me and I change colour!'**
  String get friendTalaHello;

  /// Name of Salma the dove, Yako's friend in Values House and Noor Garden.
  ///
  /// In en, this message translates to:
  /// **'Salma'**
  String get friendSalma;

  /// Salma greets the child in Values House and Noor Garden.
  ///
  /// In en, this message translates to:
  /// **'Peace be upon you! I\'m Salma the dove. Let\'s be kind together.'**
  String get friendSalmaHello;

  /// Name of the Arabic dots game, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'The dots game'**
  String get dotsGameTitle;

  /// Spoken instruction. {letter} is an Arabic letter name, for example 'بَاء'.
  ///
  /// In en, this message translates to:
  /// **'Add the dots to make {letter}'**
  String dotsGameInstruction(String letter);

  /// Said when the child's dots made another letter than the one asked for.
  ///
  /// In en, this message translates to:
  /// **'This is {letter}'**
  String dotsGameMadeOther(String letter);

  /// Screen reader label of a card with 1 to 3 dots.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{One dot} other{{count} dots}}'**
  String dotsGameChip(int count);

  /// Screen reader label of the place above the letter.
  ///
  /// In en, this message translates to:
  /// **'Above the letter'**
  String get dotsGameAbove;

  /// Screen reader label of the place below the letter.
  ///
  /// In en, this message translates to:
  /// **'Below the letter'**
  String get dotsGameBelow;

  /// Name of the Arabic harakat activity (fatha, damma, kasra), spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Short vowels'**
  String get harakatTitle;

  /// Spoken instruction. {sound} is a letter with a short vowel, for example 'بُ'.
  ///
  /// In en, this message translates to:
  /// **'Find {sound}.'**
  String harakatInstruction(String sound);

  /// Spoken on the end-of-activity celebration screen.
  ///
  /// In en, this message translates to:
  /// **'Hooray! You did it!'**
  String get celebration;

  /// Screen-reader label of the home button.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeButton;

  /// Screen-reader label of the speaker button that repeats the instruction.
  ///
  /// In en, this message translates to:
  /// **'Say it again'**
  String get repeatButton;

  /// Screen-reader label of the play again button.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get playAgainButton;

  /// Text next to the parent gate button. Children of this age cannot read, so text is fine here.
  ///
  /// In en, this message translates to:
  /// **'Grown-ups: press and hold for 3 seconds'**
  String get parentGateHint;

  /// Title of the parent settings screen.
  ///
  /// In en, this message translates to:
  /// **'Parent area'**
  String get parentAreaTitle;

  /// Label of the language picker in the parent area.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSetting;

  /// Note for parents in the parent area while voice clips are not recorded yet.
  ///
  /// In en, this message translates to:
  /// **'Letter sounds use a computer voice until the recorded voice is ready.'**
  String get draftContentNote;

  /// Title of the first-launch setup screen, for parents.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Yako\'s World'**
  String get welcomeTitle;

  /// Text on the first-launch setup screen.
  ///
  /// In en, this message translates to:
  /// **'Choose a language, then add the child who will play.'**
  String get welcomeBody;

  /// Button that opens the child profile form.
  ///
  /// In en, this message translates to:
  /// **'Add a child'**
  String get addChild;

  /// Title of the form for an existing child profile.
  ///
  /// In en, this message translates to:
  /// **'Edit child'**
  String get editChild;

  /// Label of the child's name field. Only a nickname is needed.
  ///
  /// In en, this message translates to:
  /// **'First name or nickname'**
  String get childName;

  /// Label of the age band picker.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get ageBandSetting;

  /// Age band name.
  ///
  /// In en, this message translates to:
  /// **'2–3 years: Little Explorers'**
  String get ageBandLittleExplorers;

  /// Age band name.
  ///
  /// In en, this message translates to:
  /// **'3–4 years: Curious Minds'**
  String get ageBandCuriousMinds;

  /// Age band name.
  ///
  /// In en, this message translates to:
  /// **'4–6 years: Young Learners'**
  String get ageBandYoungLearners;

  /// Age band name.
  ///
  /// In en, this message translates to:
  /// **'6–8 years: Bright Stars'**
  String get ageBandBrightStars;

  /// Label of the avatar picker.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get avatarSetting;

  /// Save button in parent forms.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveButton;

  /// Delete button in parent forms.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteButton;

  /// Cancel button in dialogs.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// Confirm dialog title.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteChildTitle(String name);

  /// Confirm dialog text.
  ///
  /// In en, this message translates to:
  /// **'This deletes the child\'s progress on this device.'**
  String get deleteChildBody;

  /// Heading of the child profiles list in the parent area.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get childrenSetting;

  /// Shown when the profile limit is reached.
  ///
  /// In en, this message translates to:
  /// **'You can add up to 6 children.'**
  String get maxChildrenNote;

  /// Spoken when the player picker opens.
  ///
  /// In en, this message translates to:
  /// **'Who is playing?'**
  String get whoIsPlaying;

  /// Note under the age picker.
  ///
  /// In en, this message translates to:
  /// **'Ages 2–3 play in toddler mode: every tap is a good tap.'**
  String get toddlerModeNote;

  /// Island name on the world map, spoken when tapped. The English literacy island.
  ///
  /// In en, this message translates to:
  /// **'Alphabet Meadow'**
  String get islandLetters;

  /// Island name on the world map, spoken when tapped.
  ///
  /// In en, this message translates to:
  /// **'Number Beach'**
  String get islandNumbers;

  /// Island name on the world map, spoken when tapped.
  ///
  /// In en, this message translates to:
  /// **'Logic Forest'**
  String get islandLogic;

  /// Island name on the world map, spoken when tapped.
  ///
  /// In en, this message translates to:
  /// **'Robot Workshop'**
  String get islandRobots;

  /// Island name on the world map, spoken when tapped.
  ///
  /// In en, this message translates to:
  /// **'Discovery Zoo'**
  String get islandZoo;

  /// Island name on the world map, spoken when tapped.
  ///
  /// In en, this message translates to:
  /// **'Music Studio'**
  String get islandMusic;

  /// Island name on the world map, spoken when tapped.
  ///
  /// In en, this message translates to:
  /// **'Art Corner'**
  String get islandArt;

  /// Island name on the world map, spoken when tapped.
  ///
  /// In en, this message translates to:
  /// **'Values House'**
  String get islandValues;

  /// Island name on the world map, spoken when tapped.
  ///
  /// In en, this message translates to:
  /// **'Noor Garden'**
  String get islandNoor;

  /// Spoken when an island that is not ready yet is tapped.
  ///
  /// In en, this message translates to:
  /// **'This island is still growing. Come back soon!'**
  String get islandComingSoon;

  /// Name of the free-play music pad on Music Studio.
  ///
  /// In en, this message translates to:
  /// **'Make music'**
  String get musicPadTitle;

  /// Spoken instruction of the music pad.
  ///
  /// In en, this message translates to:
  /// **'Tap the bars and the drum to make music!'**
  String get musicPadInstruction;

  /// Screen-reader label of one xylophone bar.
  ///
  /// In en, this message translates to:
  /// **'Bar {number}'**
  String musicBarLabel(int number);

  /// Screen-reader label of the drum pad.
  ///
  /// In en, this message translates to:
  /// **'Drum'**
  String get musicDrum;

  /// Screen-reader label of the bell pad.
  ///
  /// In en, this message translates to:
  /// **'Bell'**
  String get musicBell;

  /// Screen-reader label of the shaker pad.
  ///
  /// In en, this message translates to:
  /// **'Shaker'**
  String get musicShaker;

  /// Name of the copy-the-tune game on Music Studio.
  ///
  /// In en, this message translates to:
  /// **'Copy the tune'**
  String get echoTitle;

  /// Spoken instruction of copy the tune.
  ///
  /// In en, this message translates to:
  /// **'Listen to Yako, then play the same notes.'**
  String get echoInstruction;

  /// Spoken when Yako has finished playing the tune.
  ///
  /// In en, this message translates to:
  /// **'Your turn!'**
  String get echoYourTurn;

  /// Spoken before Yako plays the tune again; also the label of the listen button.
  ///
  /// In en, this message translates to:
  /// **'Listen again.'**
  String get echoListenAgain;

  /// Name of the free drawing board on Art Corner.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get drawingTitle;

  /// Spoken instruction of the drawing board.
  ///
  /// In en, this message translates to:
  /// **'Pick a colour and draw with your finger!'**
  String get drawingInstruction;

  /// Screen-reader label of the drawing area.
  ///
  /// In en, this message translates to:
  /// **'Drawing paper'**
  String get drawingPaper;

  /// Screen-reader label of the undo button.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get drawingUndo;

  /// Screen-reader label of the clear button. Clearing can be undone.
  ///
  /// In en, this message translates to:
  /// **'Clean the paper'**
  String get drawingClear;

  /// Screen-reader label of the thin brush.
  ///
  /// In en, this message translates to:
  /// **'Thin brush'**
  String get drawingThin;

  /// Screen-reader label of the thick brush.
  ///
  /// In en, this message translates to:
  /// **'Thick brush'**
  String get drawingThick;

  /// Screen-reader label of the eraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get drawingEraser;

  /// Name of the animal sounds game on Discovery Zoo.
  ///
  /// In en, this message translates to:
  /// **'Animal sounds'**
  String get zooTitle;

  /// Spoken question; {sound} is the animal sound word, e.g. 'Moo'. Record only the fixed part; the animal sound plays after it.
  ///
  /// In en, this message translates to:
  /// **'Who says {sound}?'**
  String zooInstruction(String sound);

  /// Name of the find-the-colour game on Art Corner.
  ///
  /// In en, this message translates to:
  /// **'Find the colour'**
  String get colorsTitle;

  /// Spoken question; {thing} is a colour or a shape with its article, e.g. 'the star'. Record only the fixed part.
  ///
  /// In en, this message translates to:
  /// **'Where is {thing}?'**
  String whereIs(String thing);

  /// Name of the memory game, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Memory match'**
  String get memoryTitle;

  /// Spoken instruction of the memory game.
  ///
  /// In en, this message translates to:
  /// **'Find two cards that are the same.'**
  String get memoryInstruction;

  /// Name of the counting game on Number Beach.
  ///
  /// In en, this message translates to:
  /// **'Count the fish'**
  String get countingTitle;

  /// Spoken question of the counting game.
  ///
  /// In en, this message translates to:
  /// **'How many fish?'**
  String get countingInstruction;

  /// Spoken after the right number is picked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One fish!} other{{count} fish!}}'**
  String fishCount(int count);

  /// Title of the parent gate maths question.
  ///
  /// In en, this message translates to:
  /// **'For grown-ups'**
  String get parentChallengeTitle;

  /// Parent gate question. The numbers are written in words so a child cannot read them.
  ///
  /// In en, this message translates to:
  /// **'What is {a} plus {b}?'**
  String parentChallengeQuestion(String a, String b);

  /// A number from 2 to 9 written in words, used by the parent gate.
  ///
  /// In en, this message translates to:
  /// **'{n, select, 2{two} 3{three} 4{four} 5{five} 6{six} 7{seven} 8{eight} 9{nine} other{{n}}}'**
  String numberWord(String n);

  /// Heading of the play settings in the parent area.
  ///
  /// In en, this message translates to:
  /// **'Play settings'**
  String get playSettings;

  /// Label of the daily time limit setting.
  ///
  /// In en, this message translates to:
  /// **'Daily play time'**
  String get dailyLimitSetting;

  /// Explains the daily time limit to parents.
  ///
  /// In en, this message translates to:
  /// **'When time is up, Yako says goodbye and goes to sleep.'**
  String get dailyLimitNote;

  /// Daily limit choice that follows the age band defaults: 20 minutes for ages 2–4, 30 for older.
  ///
  /// In en, this message translates to:
  /// **'By age (20 or 30 min)'**
  String get limitByAge;

  /// Daily limit choice with no limit.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get noLimit;

  /// A number of minutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String minutes(int count);

  /// Switch that shows or hides the Islamic content island.
  ///
  /// In en, this message translates to:
  /// **'Noor Garden'**
  String get noorGardenSetting;

  /// Explains what the Noor Garden island holds.
  ///
  /// In en, this message translates to:
  /// **'Islamic stories, du\'a and short surahs.'**
  String get noorGardenNote;

  /// Parent switch that shows every game to the child, not only the games for their age band.
  ///
  /// In en, this message translates to:
  /// **'Games for every age'**
  String get allGamesSetting;

  /// Explains the 'games for every age' switch to the parent.
  ///
  /// In en, this message translates to:
  /// **'Show all games, not only the ones for your child\'s age.'**
  String get allGamesNote;

  /// Switch that turns Yako's voice and sounds on or off.
  ///
  /// In en, this message translates to:
  /// **'Voice and sounds'**
  String get soundSetting;

  /// Switch for stronger colours and outlines.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get highContrastSetting;

  /// Spoken when the daily play time is over, while Yako goes to sleep.
  ///
  /// In en, this message translates to:
  /// **'Yako is sleepy. Time to play outside! See you tomorrow.'**
  String get sleepGoodbye;

  /// Hint on the parent gate of the sleep screen.
  ///
  /// In en, this message translates to:
  /// **'Grown-ups: hold for 3 seconds to give 10 more minutes'**
  String get moreTimeHint;

  /// Title of the parent dashboard with each child's progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTitle;

  /// Subtitle of the dashboard entry in the parent area.
  ///
  /// In en, this message translates to:
  /// **'Play time and skills for each child'**
  String get progressNote;

  /// Shown on the dashboard when no child profile exists.
  ///
  /// In en, this message translates to:
  /// **'No children yet.'**
  String get noChildrenYet;

  /// Privacy note under the dashboard.
  ///
  /// In en, this message translates to:
  /// **'This progress is stored only on this device.'**
  String get progressPrivacyNote;

  /// Play time today and over the last 7 days, in minutes.
  ///
  /// In en, this message translates to:
  /// **'Today: {today} min · This week: {week} min'**
  String playTimeSummary(int today, int week);

  /// Heading of the mastered skills list, with how many.
  ///
  /// In en, this message translates to:
  /// **'Mastered ({count})'**
  String skillsMastered(int count);

  /// Heading of the skills still being practised, with how many.
  ///
  /// In en, this message translates to:
  /// **'Practising ({count})'**
  String skillsPractising(int count);

  /// Name of a kind of skill on the dashboard.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, letter_sound{Letter sound} count{Counting} other{Skill}}'**
  String skillKind(String kind);

  /// Name of the English spelling game in Letter Garden.
  ///
  /// In en, this message translates to:
  /// **'Spell it'**
  String get spellItTitle;

  /// Spoken instruction of the spelling game; the word is said after it.
  ///
  /// In en, this message translates to:
  /// **'Put the letters in order to spell the word.'**
  String get spellItInstruction;

  /// Name of the letter matching game (English: capital to small letter).
  ///
  /// In en, this message translates to:
  /// **'Big and small letters'**
  String get letterMatchTitle;

  /// Spoken instruction of the letter matching game.
  ///
  /// In en, this message translates to:
  /// **'Drag each big letter to its small letter.'**
  String get letterMatchInstruction;

  /// Spoken instruction for ages 2-3, who tap instead of drag.
  ///
  /// In en, this message translates to:
  /// **'Tap a letter to send it home.'**
  String get letterMatchTapInstruction;

  /// Name of the adding game on Number Beach.
  ///
  /// In en, this message translates to:
  /// **'Add the shells'**
  String get addingTitle;

  /// Spoken question of the adding game.
  ///
  /// In en, this message translates to:
  /// **'How many shells in all?'**
  String get addingInstruction;

  /// Spoken after the right sum is picked, e.g. 2 and 3 make 5.
  ///
  /// In en, this message translates to:
  /// **'{a} and {b} make {total}!'**
  String sumAnswer(int a, int b, int total);

  /// Name of the number recognition game on Number Beach.
  ///
  /// In en, this message translates to:
  /// **'Find the number'**
  String get findNumberTitle;

  /// Spoken question of the find the number game.
  ///
  /// In en, this message translates to:
  /// **'Find the number {number}.'**
  String findNumberInstruction(int number);

  /// Name of the number sequence game on Number Beach.
  ///
  /// In en, this message translates to:
  /// **'What comes next?'**
  String get nextNumberTitle;

  /// Spoken question of the number sequence game.
  ///
  /// In en, this message translates to:
  /// **'Which number comes next?'**
  String get nextNumberInstruction;

  /// Name of the pattern game in Logic Forest.
  ///
  /// In en, this message translates to:
  /// **'Patterns'**
  String get patternsTitle;

  /// Spoken question of the pattern game.
  ///
  /// In en, this message translates to:
  /// **'Which one comes next?'**
  String get patternsInstruction;

  /// Name of the odd one out game in Logic Forest.
  ///
  /// In en, this message translates to:
  /// **'Odd one out'**
  String get oddOneOutTitle;

  /// Spoken question of the odd one out game.
  ///
  /// In en, this message translates to:
  /// **'Which one is different?'**
  String get oddOneOutInstruction;

  /// Name of the size game in Logic Forest.
  ///
  /// In en, this message translates to:
  /// **'Big and small'**
  String get bigAndSmallTitle;

  /// Spoken question of the size game: pick the biggest picture.
  ///
  /// In en, this message translates to:
  /// **'Tap the biggest one.'**
  String get sizeBiggestInstruction;

  /// Spoken question of the size game: pick the smallest picture.
  ///
  /// In en, this message translates to:
  /// **'Tap the smallest one.'**
  String get sizeSmallestInstruction;

  /// Colour name, spoken when a toddler taps a red picture.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get colorRed;

  /// Colour name, spoken when a toddler taps a blue picture.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colorBlue;

  /// Colour name, spoken when a toddler taps a yellow picture.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get colorYellow;

  /// Colour name, spoken when a toddler taps a green picture.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colorGreen;

  /// Name of the comparing game on Number Beach.
  ///
  /// In en, this message translates to:
  /// **'More or fewer'**
  String get moreOrFewerTitle;

  /// Spoken question: pick the group with more starfish.
  ///
  /// In en, this message translates to:
  /// **'Which has more starfish?'**
  String get compareMoreInstruction;

  /// Spoken question: pick the group with fewer starfish.
  ///
  /// In en, this message translates to:
  /// **'Which has fewer starfish?'**
  String get compareFewerInstruction;

  /// Name of the number tracing game.
  ///
  /// In en, this message translates to:
  /// **'Trace the numbers'**
  String get tracingNumbersTitle;

  /// Spoken instruction of tracing games.
  ///
  /// In en, this message translates to:
  /// **'Follow the dots with your finger.'**
  String get tracingInstruction;

  /// Robot Workshop activity: move Bip one arrow at a time.
  ///
  /// In en, this message translates to:
  /// **'Drive Bip'**
  String get robotDriveTitle;

  /// Spoken instruction for Drive Bip.
  ///
  /// In en, this message translates to:
  /// **'Help Bip reach the star. Tap an arrow to move.'**
  String get robotDriveInstruction;

  /// Robot Workshop activity: build a row of arrows, then run it.
  ///
  /// In en, this message translates to:
  /// **'Plan Bip\'s path'**
  String get robotPlanTitle;

  /// Spoken instruction for Plan Bip's path.
  ///
  /// In en, this message translates to:
  /// **'Put the arrows in order, then press play.'**
  String get robotPlanInstruction;

  /// Robot Workshop activity: fix one wrong arrow in a given row.
  ///
  /// In en, this message translates to:
  /// **'Fix Bip\'s path'**
  String get robotFixTitle;

  /// Spoken instruction for Fix Bip's path.
  ///
  /// In en, this message translates to:
  /// **'One arrow is wrong. Tap it to turn it, then press play.'**
  String get robotFixInstruction;

  /// Button that runs Bip's row of arrows.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get robotPlayButton;

  /// Gentle hint when Bip does not reach the star.
  ///
  /// In en, this message translates to:
  /// **'Almost! Let\'s try again.'**
  String get robotTryAgain;

  /// Arrow card label for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get robotUp;

  /// Arrow card label for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get robotDown;

  /// Arrow card label for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get robotLeft;

  /// Arrow card label for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get robotRight;

  /// Name of the letter tracing activity, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Trace the letters'**
  String get tracingLettersTitle;

  /// Name of the English blending activity (sounds to a word), spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Blend the sounds'**
  String get blendingTitle;

  /// Spoken instruction. {sound} is a word said sound by sound, for example 'kuh, ah, tuh'.
  ///
  /// In en, this message translates to:
  /// **'Listen: {sound}. Which word is it?'**
  String blendingInstruction(String sound);

  /// Name of the English rhyming activity (cat and hat), spoken when its tile is tapped. Shown in English only.
  ///
  /// In en, this message translates to:
  /// **'Rhyme pairs'**
  String get rhymePairsTitle;

  /// Spoken instruction of the rhyme pairs game.
  ///
  /// In en, this message translates to:
  /// **'Tap two pictures that rhyme.'**
  String get rhymePairsInstruction;

  /// Said after the two words of a rhyming pair.
  ///
  /// In en, this message translates to:
  /// **'They rhyme!'**
  String get rhymePairsMatch;

  /// Said gently after two words that do not rhyme.
  ///
  /// In en, this message translates to:
  /// **'Hmm, these two do not rhyme. Listen again.'**
  String get rhymePairsNoMatch;

  /// Name of the English sight words activity, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Tricky words'**
  String get sightWordsTitle;

  /// Spoken instruction. {sound} is a word, for example 'the'.
  ///
  /// In en, this message translates to:
  /// **'Find the word {sound}.'**
  String sightWordsInstruction(String sound);

  /// Name of the French syllables activity, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Syllables'**
  String get syllablesTitle;

  /// Spoken instruction. {sound} is a syllable, for example 'ma'.
  ///
  /// In en, this message translates to:
  /// **'Find the syllable {sound}.'**
  String syllablesInstruction(String sound);

  /// Switch for tap, right-answer and celebration sounds.
  ///
  /// In en, this message translates to:
  /// **'Sound effects'**
  String get soundEffectsSetting;

  /// Switch for the calm music on the world map.
  ///
  /// In en, this message translates to:
  /// **'Background music'**
  String get musicSetting;

  /// Name of the shapes game on Number Beach.
  ///
  /// In en, this message translates to:
  /// **'Shapes hunt'**
  String get shapeHuntTitle;

  /// Spoken question of the shapes game.
  ///
  /// In en, this message translates to:
  /// **'Find the circle.'**
  String get findCircleInstruction;

  /// Spoken question of the shapes game.
  ///
  /// In en, this message translates to:
  /// **'Find the square.'**
  String get findSquareInstruction;

  /// Spoken question of the shapes game.
  ///
  /// In en, this message translates to:
  /// **'Find the triangle.'**
  String get findTriangleInstruction;

  /// Spoken question of the shapes game.
  ///
  /// In en, this message translates to:
  /// **'Find the star.'**
  String get findStarInstruction;

  /// Spoken question of the shapes game.
  ///
  /// In en, this message translates to:
  /// **'Find the heart.'**
  String get findHeartInstruction;

  /// Shape name, spoken when a toddler taps a circle.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get shapeCircle;

  /// Shape name, spoken when a toddler taps a square.
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get shapeSquare;

  /// Shape name, spoken when a toddler taps a triangle.
  ///
  /// In en, this message translates to:
  /// **'Triangle'**
  String get shapeTriangle;

  /// Shape name, spoken when a toddler taps a star.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get shapeStar;

  /// Shape name, spoken when a toddler taps a heart.
  ///
  /// In en, this message translates to:
  /// **'Heart'**
  String get shapeHeart;

  /// Name of the short surahs activity in Noor Garden, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Short surahs'**
  String get noorSurahsTitle;

  /// Spoken instruction of the short surahs activity.
  ///
  /// In en, this message translates to:
  /// **'Choose a surah. Listen, then say it after the reciter.'**
  String get noorSurahsInstruction;

  /// Spoken when the child has listened to every ayah. Encouragement only, never a score.
  ///
  /// In en, this message translates to:
  /// **'Masha\'Allah! You listened to the whole surah.'**
  String get noorSurahDone;

  /// Screen-reader label of the surah player's repeat-after-me button while it is on (a child repeats each ayah). Tapping turns it off.
  ///
  /// In en, this message translates to:
  /// **'Repeat after me: on'**
  String get noorRepeatOn;

  /// Same button while repeat-after-me is off (only the reciter is heard). Tapping turns it on.
  ///
  /// In en, this message translates to:
  /// **'Repeat after me: off'**
  String get noorRepeatOff;

  /// Note for parents while the qari's recitation is not recorded yet. Quran is never read by the computer voice.
  ///
  /// In en, this message translates to:
  /// **'The recorded Warsh recitation is coming soon. Until then, read along with your child.'**
  String get noorRecitationPending;

  /// Screen-reader label of the back button.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backButton;

  /// Screen-reader label of the play button.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playButton;

  /// Screen-reader label of the pause button.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseButton;

  /// Name of the wudu (ablution) activity, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Wudu steps'**
  String get noorWuduTitle;

  /// Spoken instruction of the wudu order activity.
  ///
  /// In en, this message translates to:
  /// **'Let\'s make wudu! Tap the step that comes next.'**
  String get noorWuduInstruction;

  /// Name of the salah positions activity, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Salah positions'**
  String get noorSalahTitle;

  /// Spoken instruction of the salah order activity.
  ///
  /// In en, this message translates to:
  /// **'Let\'s pray one rak\'ah! Tap the position that comes next.'**
  String get noorSalahInstruction;

  /// Gentle hint in 'put in order' activities after a card that is not next. Never says 'wrong'.
  ///
  /// In en, this message translates to:
  /// **'Hmm, what comes next?'**
  String get sequenceWhatNext;

  /// Name of the daily du'a activity, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Daily du\'a'**
  String get noorDuaTitle;

  /// Spoken instruction of the daily du'a activity.
  ///
  /// In en, this message translates to:
  /// **'Listen to Yako\'s du\'a. When do we say it? Tap the picture.'**
  String get noorDuaInstruction;

  /// Screen-reader label of the button that goes to the next round.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextButton;

  /// Name of the good character activity, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Kind choices'**
  String get noorKindTitle;

  /// Spoken after the child chooses the kind action.
  ///
  /// In en, this message translates to:
  /// **'That is kind! Masha\'Allah!'**
  String get kindPraise;

  /// Gentle hint after the other action. Never says 'wrong'.
  ///
  /// In en, this message translates to:
  /// **'Hmm, how would they feel? Look again.'**
  String get kindThinkAgain;

  /// Name of Yako's little cousin Fati (about 3).
  ///
  /// In en, this message translates to:
  /// **'Fati'**
  String get animCousinFati;

  /// Name of Yako's cousin Jasmine.
  ///
  /// In en, this message translates to:
  /// **'Jasmine'**
  String get animCousinJasmine;

  /// Name of Yako's cousin Jawhar.
  ///
  /// In en, this message translates to:
  /// **'Jawhar'**
  String get animCousinJawhar;

  /// Name of Yako's baby cousin Lyna (1 and a half).
  ///
  /// In en, this message translates to:
  /// **'Lyna'**
  String get animCousinLyna;

  /// Name of the island with picture stories about Yako's cousins, spoken when it is tapped.
  ///
  /// In en, this message translates to:
  /// **'Story Tree'**
  String get storyIslandName;

  /// Title of the story where Fati shares her apple, spoken when its card is tapped.
  ///
  /// In en, this message translates to:
  /// **'Fati\'s apple'**
  String get storyFatiAppleTitle;

  /// Title of the story where Jawhar takes turns with his football.
  ///
  /// In en, this message translates to:
  /// **'Jawhar\'s ball'**
  String get storyJawharBallTitle;

  /// Title of the story where Jasmine tidies the toys and reads with Yako.
  ///
  /// In en, this message translates to:
  /// **'Jasmine tidies up'**
  String get storyJasmineTidyTitle;

  /// Title of the Ramadan evening story with all the cousins.
  ///
  /// In en, this message translates to:
  /// **'Lantern night'**
  String get storyRamadanTitle;

  /// Spoken in a story after the child picks the kind choice.
  ///
  /// In en, this message translates to:
  /// **'How kind!'**
  String get storyKindPraise;

  /// Gentle hint in a story (ages 4+) after a choice that is not the kind one. Never says 'wrong'.
  ///
  /// In en, this message translates to:
  /// **'Hmm. Which is kinder?'**
  String get storyThinkAgain;

  /// Spoken for ages 2-4 after a choice that is not the kind one; the kind choice is then shown. Never a failure.
  ///
  /// In en, this message translates to:
  /// **'Let\'s be kind, like this!'**
  String get storyKindShown;

  /// Spoken in a story after a choice where every answer is fine (which book to read).
  ///
  /// In en, this message translates to:
  /// **'Good choice!'**
  String get storyGoodChoice;

  /// Spoken when the last page of a story is done.
  ///
  /// In en, this message translates to:
  /// **'The end! What a lovely story.'**
  String get storyTheEnd;

  /// Picture choice in a story: share with the other child. Screen-reader label.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get storyOptionShare;

  /// Picture choice in a story: keep everything. Screen-reader label.
  ///
  /// In en, this message translates to:
  /// **'Keep it all'**
  String get storyOptionKeep;

  /// Picture choice in a story: walk away. Screen-reader label.
  ///
  /// In en, this message translates to:
  /// **'Walk away'**
  String get storyOptionWalkAway;

  /// Picture choice in a story: let the other child have a turn with the ball. Screen-reader label.
  ///
  /// In en, this message translates to:
  /// **'Give a turn'**
  String get storyOptionGiveTurn;

  /// Picture choice in a story: keep playing alone. Screen-reader label.
  ///
  /// In en, this message translates to:
  /// **'Keep playing'**
  String get storyOptionKeepPlaying;

  /// Picture choice in a story: tidy the toys. Screen-reader label.
  ///
  /// In en, this message translates to:
  /// **'Tidy up'**
  String get storyOptionTidy;

  /// Picture choice in a story: a red book. Screen-reader label.
  ///
  /// In en, this message translates to:
  /// **'Red book'**
  String get storyOptionRedBook;

  /// Picture choice in a story: a blue book. Screen-reader label.
  ///
  /// In en, this message translates to:
  /// **'Blue book'**
  String get storyOptionBlueBook;

  /// Picture choice in a story: a green book. Screen-reader label.
  ///
  /// In en, this message translates to:
  /// **'Green book'**
  String get storyOptionGreenBook;

  /// Yako's name, read by screen readers on story characters the child can tap.
  ///
  /// In en, this message translates to:
  /// **'Yako'**
  String get storyNameYako;

  /// Fati's name, read by screen readers on story characters the child can tap.
  ///
  /// In en, this message translates to:
  /// **'Fati'**
  String get storyNameFati;

  /// Jasmine's name, read by screen readers on story characters the child can tap.
  ///
  /// In en, this message translates to:
  /// **'Jasmine'**
  String get storyNameJasmine;

  /// Name of the baby cousin Lyna, spoken when she is picked.
  ///
  /// In en, this message translates to:
  /// **'Lyna'**
  String get storyNameLyna;

  /// Jawhar's name, read by screen readers on story characters the child can tap.
  ///
  /// In en, this message translates to:
  /// **'Jawhar'**
  String get storyNameJawhar;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Fati has a big red apple.'**
  String get storyFatiApple1;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Yako is hungry. His tummy rumbles!'**
  String get storyFatiApple2;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'What should Fati do?'**
  String get storyFatiApple3;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Let\'s cut it. Count the pieces!'**
  String get storyFatiApple4;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Yako and Fati eat together. Yum!'**
  String get storyFatiApple5;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Sharing makes everyone happy!'**
  String get storyFatiApple6;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Jawhar loves to play football.'**
  String get storyJawharBall1;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Fati wants a turn too.'**
  String get storyJawharBall2;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'What should Jawhar do?'**
  String get storyJawharBall3;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Kick, Fati! Then it is Jawhar\'s turn.'**
  String get storyJawharBall4;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Count the goals with Jawhar!'**
  String get storyJawharBall5;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Taking turns is more fun!'**
  String get storyJawharBall6;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Oh no! Toys everywhere!'**
  String get storyJasmineTidy1;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'What should Jasmine do?'**
  String get storyJasmineTidy2;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Help Jasmine put the toys away!'**
  String get storyJasmineTidy3;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'All tidy! Now it is story time.'**
  String get storyJasmineTidy4;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Which book shall we read?'**
  String get storyJasmineTidy5;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Thank you, Jasmine! Reading together is cosy.'**
  String get storyJasmineTidy6;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Look at the moon. It is Ramadan!'**
  String get storyRamadan1;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Light the lanterns! Count them.'**
  String get storyRamadan2;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'The sun sets. Time for iftar!'**
  String get storyRamadan3;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Jasmine has cookies. What should she do?'**
  String get storyRamadan4;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Jawhar helps carry the food.'**
  String get storyRamadan5;

  /// One narrated line of a picture story (at most 8 words in English), spoken by the narrator.
  ///
  /// In en, this message translates to:
  /// **'Together they make du\'a. Ramadan Kareem!'**
  String get storyRamadan6;

  /// Name of the letter balloons activity, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Letter balloons'**
  String get gamesALetterBalloonsTitle;

  /// Spoken instruction of letter balloons; the letter's sound clip follows.
  ///
  /// In en, this message translates to:
  /// **'Pop the balloons that say: {sound}'**
  String gamesABalloonsInstruction(String sound);

  /// Name of the first sound activity, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'First sound'**
  String get gamesAFirstSoundTitle;

  /// Spoken question of first sound; the letter's sound clip follows.
  ///
  /// In en, this message translates to:
  /// **'What starts with {sound}?'**
  String gamesAFirstSoundInstruction(String sound);

  /// Name of the feed the camel activity, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Feed Jamal'**
  String get gamesAFeedCamelTitle;

  /// Spoken instruction of feed the camel; the number clip follows.
  ///
  /// In en, this message translates to:
  /// **'Jamal wants dates! Give him {count}.'**
  String gamesAFeedCamelInstruction(int count);

  /// Jamal thanks the child after the right number of dates.
  ///
  /// In en, this message translates to:
  /// **'Yum! Thank you!'**
  String get gamesAFeedCamelYum;

  /// Gentle hint when the bowl has too few dates. Never says 'wrong'.
  ///
  /// In en, this message translates to:
  /// **'More, please!'**
  String get gamesAFeedCamelMore;

  /// Gentle hint when the bowl has too many dates. Never says 'wrong'.
  ///
  /// In en, this message translates to:
  /// **'Oh, too many!'**
  String get gamesAFeedCamelLess;

  /// Label of the button that gives the dates to Jamal.
  ///
  /// In en, this message translates to:
  /// **'Give'**
  String get gamesAGiveButton;

  /// Name of the number train activity, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Number train'**
  String get gamesANumberTrainTitle;

  /// Spoken question of the number train.
  ///
  /// In en, this message translates to:
  /// **'Which number is missing?'**
  String get gamesANumberTrainInstruction;

  /// Name of the find the shadow activity, also its spoken instruction.
  ///
  /// In en, this message translates to:
  /// **'Find the shadow'**
  String get gamesAShadowTitle;

  /// Name of the what's missing activity, also its spoken question.
  ///
  /// In en, this message translates to:
  /// **'What\'s missing?'**
  String get gamesAMissingTitle;

  /// Said while the pictures to remember are shown.
  ///
  /// In en, this message translates to:
  /// **'Look closely!'**
  String get gamesAMissingLook;

  /// Name of the Arabic sun and moon letters game (sort words by how the lam of al- sounds), spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Sun and moon letters'**
  String get sunMoonTitle;

  /// Spoken instruction of the sun and moon letters game.
  ///
  /// In en, this message translates to:
  /// **'Can you hear the lam? Put the word with the moon. You can\'t hear it? Put it with the sun.'**
  String get sunMoonInstruction;

  /// Spoken after a word goes to the wrong side in the sun and moon letters game.
  ///
  /// In en, this message translates to:
  /// **'Listen carefully! Can you hear the lam?'**
  String get sunMoonHint;

  /// Name of the 'Where do I live?' zoo game, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Where do I live?'**
  String get gamesBHomesTitle;

  /// Spoken instruction: sort each animal into its home (farm, sea, jungle, sky).
  ///
  /// In en, this message translates to:
  /// **'Where does it live?'**
  String get gamesBHomesInstruction;

  /// Name of the 'Who's hiding?' zoo game, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Who\'s hiding?'**
  String get gamesBHidingTitle;

  /// Spoken before the hiding animal's sound. Also the screen-reader label of the bush.
  ///
  /// In en, this message translates to:
  /// **'Who is hiding? Listen!'**
  String get gamesBHidingInstruction;

  /// Name of the loud and quiet drum game, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Loud and quiet'**
  String get gamesBLoudQuietTitle;

  /// Mimi asks for a loud drum beat. Also the label of the big loud drum.
  ///
  /// In en, this message translates to:
  /// **'Loud!'**
  String get gamesBLoud;

  /// Mimi asks for a quiet drum beat. Also the label of the small quiet drum.
  ///
  /// In en, this message translates to:
  /// **'Quiet!'**
  String get gamesBQuiet;

  /// Spoken before Mimi plays beats for older children to copy.
  ///
  /// In en, this message translates to:
  /// **'Listen, then play it on the drums!'**
  String get gamesBLoudQuietListen;

  /// Name of the stamping game on Art Corner, spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Stamp a picture'**
  String get gamesBStampTitle;

  /// Spoken instruction of the stamping game.
  ///
  /// In en, this message translates to:
  /// **'Pick a stamp, then tap the picture!'**
  String get gamesBStampInstruction;

  /// Label of the button that changes the stamping game's background.
  ///
  /// In en, this message translates to:
  /// **'Change the background'**
  String get gamesBStampBackground;

  /// Name of the robot game where Bip collects every star.
  ///
  /// In en, this message translates to:
  /// **'Collect the stars'**
  String get gamesBRobotCollectTitle;

  /// Spoken instruction of Collect the stars.
  ///
  /// In en, this message translates to:
  /// **'Pick up all the stars, then press play.'**
  String get gamesBRobotCollectInstruction;

  /// Name of the cousins' good deeds game on Values House.
  ///
  /// In en, this message translates to:
  /// **'Good deeds'**
  String get gamesBDeedsTitle;

  /// Asked while a cousin's picture is shown.
  ///
  /// In en, this message translates to:
  /// **'What good deed do you see?'**
  String get gamesBDeedsQuestion;

  /// Spoken after the right good deed is picked.
  ///
  /// In en, this message translates to:
  /// **'Yes! That\'s a good deed!'**
  String get gamesBDeedsPraise;

  /// Title of the scratch-to-reveal game on the Zoo island.
  ///
  /// In en, this message translates to:
  /// **'Scratch and find'**
  String get scratchTitle;

  /// Spoken instruction of scratch to reveal.
  ///
  /// In en, this message translates to:
  /// **'Rub the colours away to find the hidden animal!'**
  String get scratchInstruction;

  /// Title of the copy-the-mosaic game on Logic Forest.
  ///
  /// In en, this message translates to:
  /// **'Copy the pattern'**
  String get copyPatternTitle;

  /// Spoken instruction of copy the pattern.
  ///
  /// In en, this message translates to:
  /// **'Make the same picture! Pick a colour, then tap a square.'**
  String get copyPatternInstruction;

  /// Accessibility label of the model pattern or train.
  ///
  /// In en, this message translates to:
  /// **'The picture to copy'**
  String get copyPatternModel;

  /// Said when a copied pattern has cells that differ; those cells are emptied.
  ///
  /// In en, this message translates to:
  /// **'Almost! Try the empty ones again.'**
  String get copyPatternAlmost;

  /// Title of the rebuild-the-train memory game on Logic Forest.
  ///
  /// In en, this message translates to:
  /// **'Train from memory'**
  String get copyTrainTitle;

  /// Said while the train to remember is shown.
  ///
  /// In en, this message translates to:
  /// **'Look at the train! Remember its colours.'**
  String get copyTrainLook;

  /// Spoken instruction once the train has gone.
  ///
  /// In en, this message translates to:
  /// **'Now build the same train!'**
  String get copyTrainInstruction;

  /// Button that shows the train again.
  ///
  /// In en, this message translates to:
  /// **'Look again'**
  String get copyTrainLookAgain;

  /// Title of the on/under/in/next-to game on Logic Forest.
  ///
  /// In en, this message translates to:
  /// **'Where is it?'**
  String get placesTitle;

  /// Question: tap the scene with the animal on the crate.
  ///
  /// In en, this message translates to:
  /// **'Which one is on the crate?'**
  String get placesAskOn;

  /// Question: tap the scene with the animal under the crate.
  ///
  /// In en, this message translates to:
  /// **'Which one is under the crate?'**
  String get placesAskUnder;

  /// Question: tap the scene with the animal in the crate.
  ///
  /// In en, this message translates to:
  /// **'Which one is in the crate?'**
  String get placesAskIn;

  /// Question: tap the scene with the animal next to the crate.
  ///
  /// In en, this message translates to:
  /// **'Which one is next to the crate?'**
  String get placesAskNextTo;

  /// Names the place in a scene.
  ///
  /// In en, this message translates to:
  /// **'On the crate!'**
  String get placesOn;

  /// Names the place in a scene.
  ///
  /// In en, this message translates to:
  /// **'Under the crate!'**
  String get placesUnder;

  /// Names the place in a scene.
  ///
  /// In en, this message translates to:
  /// **'In the crate!'**
  String get placesIn;

  /// Names the place in a scene.
  ///
  /// In en, this message translates to:
  /// **'Next to the crate!'**
  String get placesNextTo;

  /// Parent area: title of the page that credits third-party sounds, fonts and texts.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get creditsTitle;

  /// Parent area: thank-you line at the top of the credits page.
  ///
  /// In en, this message translates to:
  /// **'Yako\'s World is free and open. It uses these free sounds, fonts and texts. Thank you to everyone who shared them.'**
  String get creditsNote;

  /// Title of the tic-tac-toe game against Yako on Logic Forest.
  ///
  /// In en, this message translates to:
  /// **'Play with Yako'**
  String get tictactoeTitle;

  /// Spoken instruction of the tic-tac-toe game: the child plays stars, Yako plays moons.
  ///
  /// In en, this message translates to:
  /// **'You are the star, Yako is the moon. Put three stars in a row!'**
  String get tictactoeInstruction;

  /// Said when the child makes three in a row in tic-tac-toe.
  ///
  /// In en, this message translates to:
  /// **'Three stars in a row! You win!'**
  String get tictactoeYouWin;

  /// Friendly line after a draw or a Yako win in tic-tac-toe; a new board follows. Never a failure message.
  ///
  /// In en, this message translates to:
  /// **'Good game! Again?'**
  String get tictactoeGoodGame;

  /// Screen-reader label of a square with the child's star.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get tictactoeStar;

  /// Screen-reader label of a square with Yako's moon.
  ///
  /// In en, this message translates to:
  /// **'Moon'**
  String get tictactoeMoon;

  /// Screen-reader label of an empty square on the tic-tac-toe board.
  ///
  /// In en, this message translates to:
  /// **'Empty square'**
  String get tictactoeEmpty;

  /// Name of the fair share activity (share dates equally between friends), spoken when its tile is tapped.
  ///
  /// In en, this message translates to:
  /// **'Fair share'**
  String get fairShareTitle;

  /// Spoken instruction of fair share: tap a friend's plate to give a date until the tray is empty.
  ///
  /// In en, this message translates to:
  /// **'Share all the dates. Every friend gets the same!'**
  String get fairShareInstruction;

  /// Said when the dates are shared equally; the number clip follows.
  ///
  /// In en, this message translates to:
  /// **'Everyone has {count}!'**
  String fairShareEveryoneHas(int count);

  /// Praise after a fair share, said after fairShareEveryoneHas.
  ///
  /// In en, this message translates to:
  /// **'That\'s fair!'**
  String get fairShareFair;

  /// Gentle hint when the tray is empty but the plates differ. Never says 'wrong'.
  ///
  /// In en, this message translates to:
  /// **'Hmm, is it fair?'**
  String get fairShareIsItFair;

  /// Accessibility label of a friend's plate: tapping it gives one date.
  ///
  /// In en, this message translates to:
  /// **'Give a date'**
  String get fairSharePlate;

  /// Accessibility label of a date on a plate: tapping it puts it back on the tray.
  ///
  /// In en, this message translates to:
  /// **'Put the date back'**
  String get fairShareTakeBack;

  /// Title of the balance scale game on Number Beach.
  ///
  /// In en, this message translates to:
  /// **'Balance the scale'**
  String get balanceTitle;

  /// Spoken instruction of the balance game; the number clip follows.
  ///
  /// In en, this message translates to:
  /// **'Make the scale level! The basket weighs {count}.'**
  String balanceInstruction(int count);

  /// Jamal's hint when the weights are heavier than the basket. Never a failure.
  ///
  /// In en, this message translates to:
  /// **'Too heavy! Take one off.'**
  String get balanceTooHeavy;

  /// Praise when the scale is level with three or more weights; the number clip follows.
  ///
  /// In en, this message translates to:
  /// **'That makes {count}!'**
  String balanceThatMakes(int count);

  /// Accessibility label of a numbered weight block.
  ///
  /// In en, this message translates to:
  /// **'Weight {count}'**
  String balanceWeight(int count);

  /// Parent area: title of the page that shows the app's privacy policy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyTitle;

  /// Name of the song box on Music Studio: tap a card to hear a song.
  ///
  /// In en, this message translates to:
  /// **'Song box'**
  String get songBoxTitle;

  /// Spoken instruction of the song box.
  ///
  /// In en, this message translates to:
  /// **'Tap a picture to hear a song! Tap it again to stop.'**
  String get songBoxInstruction;

  /// Switch that keeps the app fullscreen on a computer and blocks keys that open other apps.
  ///
  /// In en, this message translates to:
  /// **'Kid lock on this computer'**
  String get kidLockSetting;

  /// Explains the kid lock switch to the parent.
  ///
  /// In en, this message translates to:
  /// **'Full screen. The Windows key, Alt+Tab and Task Manager are blocked. Alt+F4 still closes the app.'**
  String get kidLockNote;

  /// Button in the parent area that closes the app on a computer.
  ///
  /// In en, this message translates to:
  /// **'Close Yako\'s World'**
  String get closeAppButton;

  /// Setting for how big the mouse pointer is.
  ///
  /// In en, this message translates to:
  /// **'Mouse pointer size'**
  String get pointerSizeSetting;

  /// Explains the mouse pointer size setting to the parent.
  ///
  /// In en, this message translates to:
  /// **'A bigger pointer is easier for little ones to follow.'**
  String get pointerSizeNote;

  /// Mouse pointer size: the computer's own pointer.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get pointerNormal;

  /// Mouse pointer size, one step above normal.
  ///
  /// In en, this message translates to:
  /// **'Big'**
  String get pointerBig;

  /// Mouse pointer size, two steps above normal.
  ///
  /// In en, this message translates to:
  /// **'Bigger'**
  String get pointerBigger;

  /// Largest mouse pointer size.
  ///
  /// In en, this message translates to:
  /// **'Huge'**
  String get pointerHuge;

  /// Name of the video player, on the home screen and in the parent area.
  ///
  /// In en, this message translates to:
  /// **'Yako TV'**
  String get tvTitle;

  /// Spoken on the video shelf.
  ///
  /// In en, this message translates to:
  /// **'Pick a video to watch!'**
  String get tvPick;

  /// Spoken when the day's TV limit is reached.
  ///
  /// In en, this message translates to:
  /// **'TV time is over for today. Let\'s play a game!'**
  String get tvTimeUp;

  /// Spoken when a video file cannot be played.
  ///
  /// In en, this message translates to:
  /// **'Oh! This video won\'t play. Let\'s pick another one.'**
  String get tvCantPlay;

  /// Screen reader label of the play button.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get tvPlay;

  /// Screen reader label of the pause button.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get tvPause;

  /// Screen reader label of the button that leaves a video.
  ///
  /// In en, this message translates to:
  /// **'Back to the videos'**
  String get tvBack;

  /// Parent area: what the Yako TV page is for.
  ///
  /// In en, this message translates to:
  /// **'Videos and watch time'**
  String get tvSettingsNote;

  /// Parent setting: TV on or off.
  ///
  /// In en, this message translates to:
  /// **'Show Yako TV to my child'**
  String get tvShowSetting;

  /// Parent setting: the daily TV limit.
  ///
  /// In en, this message translates to:
  /// **'TV time per day'**
  String get tvLimitSetting;

  /// Explains the TV limit.
  ///
  /// In en, this message translates to:
  /// **'For each child. It is part of the daily play time.'**
  String get tvLimitNote;

  /// TV limit choice that follows the child's age band.
  ///
  /// In en, this message translates to:
  /// **'By age (10 or 15 min)'**
  String get tvLimitByAge;

  /// Heading above the videos a parent added.
  ///
  /// In en, this message translates to:
  /// **'Your videos'**
  String get tvYourVideos;

  /// Heading above the videos that come with the app.
  ///
  /// In en, this message translates to:
  /// **'Included videos'**
  String get tvIncludedVideos;

  /// Button that opens the device's file picker.
  ///
  /// In en, this message translates to:
  /// **'Add videos'**
  String get tvAddVideos;

  /// Shown while videos are copied into the app.
  ///
  /// In en, this message translates to:
  /// **'Copying…'**
  String get tvAdding;

  /// Explains adding videos.
  ///
  /// In en, this message translates to:
  /// **'Choose MP4 videos on this device. They are copied into the app, play without internet and never leave the device.'**
  String get tvAddNote;

  /// Shown when files could not be copied.
  ///
  /// In en, this message translates to:
  /// **'Could not add: {names}. Use MP4 files and check the free space.'**
  String tvAddFailed(String names);

  /// Shown when the file picker fails.
  ///
  /// In en, this message translates to:
  /// **'The file window could not open.'**
  String get tvPickerFailed;

  /// Size of a video.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String tvMegabytes(int size);

  /// Dialog title and button.
  ///
  /// In en, this message translates to:
  /// **'Rename video'**
  String get tvRename;

  /// Asks before deleting a video.
  ///
  /// In en, this message translates to:
  /// **'Delete {title}?'**
  String tvDeleteTitle(String title);

  /// Explains what deleting does.
  ///
  /// In en, this message translates to:
  /// **'It is removed from Yako TV. Your original file stays where it is.'**
  String get tvDeleteNote;

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'Hello! I\'m {name}. Let\'s play!'**
  String castHello(String name);

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'You are the star, {name} is the moon. Tap a column to drop a disc. Make four in a row!'**
  String castFourInARow(String name);

  /// The same line about another character, when the child plays as someone other than Yako. gender is girl or boy; when two characters do something together it is girl only if both are girls.
  ///
  /// In en, this message translates to:
  /// **'{name} hid a secret colour code. Pick a colour for each place, then press the tick. A star means right colour, right place. A circle means right colour, wrong place.'**
  String castCode(String name, String gender);

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'Play with {name}'**
  String castPlayWith(String name);

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'You are the star, {name} is the moon. Put three stars in a row!'**
  String castTicTacToe(String name);

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'Listen to {name}, then play the same notes.'**
  String castEcho(String name);

  /// The same line about another character, when the child plays as someone other than Yako. gender is girl or boy; when two characters do something together it is girl only if both are girls.
  ///
  /// In en, this message translates to:
  /// **'{name} is sleepy. Time to play outside! See you tomorrow.'**
  String castSleepy(String name, String gender);

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'Listen to {name} and tap the right pillar of Islam.'**
  String castPillars(String name);

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'Ramadan is here! Listen to {name} and tap the right picture.'**
  String castRamadan(String name);

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'Listen to {name}\'s du\'a. When do we say it? Tap the picture.'**
  String castDua(String name);

  /// The same line about another character, when the child plays as someone other than Yako. gender is girl or boy; when two characters do something together it is girl only if both are girls.
  ///
  /// In en, this message translates to:
  /// **'How does {name} feel?'**
  String castFeelsTitle(String name, String gender);

  /// The same line about another character, when the child plays as someone other than Yako. gender is girl or boy; when two characters do something together it is girl only if both are girls.
  ///
  /// In en, this message translates to:
  /// **'Look at {name}. How does {gender, select, girl{she} other{he}} feel?'**
  String castFeels(String name, String gender);

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s apple'**
  String castAppleTitle(String name);

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'{name} has a big red apple.'**
  String castHasApple(String name);

  /// The same line about another character, when the child plays as someone other than Yako. gender is girl or boy; when two characters do something together it is girl only if both are girls.
  ///
  /// In en, this message translates to:
  /// **'{name} is hungry. {gender, select, girl{Her} other{His}} tummy rumbles!'**
  String castHungry(String name, String gender);

  /// The same line about another character, when the child plays as someone other than Yako. gender is girl or boy; when two characters do something together it is girl only if both are girls.
  ///
  /// In en, this message translates to:
  /// **'What should {name} do?'**
  String castWhatToDo(String name, String gender);

  /// The same line about another character, when the child plays as someone other than Yako. gender is girl or boy; when two characters do something together it is girl only if both are girls.
  ///
  /// In en, this message translates to:
  /// **'{name} and {other} eat together. Yum!'**
  String castEatTogether(String name, String other, String gender);

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s ball'**
  String castBallTitle(String name);

  /// The same line about another character, when the child plays as someone other than Yako. gender is girl or boy; when two characters do something together it is girl only if both are girls.
  ///
  /// In en, this message translates to:
  /// **'{name} loves to play football.'**
  String castLovesFootball(String name, String gender);

  /// The same line about another character, when the child plays as someone other than Yako. gender is girl or boy; when two characters do something together it is girl only if both are girls.
  ///
  /// In en, this message translates to:
  /// **'{name} wants a turn too.'**
  String castWantsTurn(String name, String gender);

  /// The same line about another character, when the child plays as someone other than Yako. gender is girl or boy; when two characters do something together it is girl only if both are girls.
  ///
  /// In en, this message translates to:
  /// **'Kick, {name}! Then it is {other}\'s turn.'**
  String castKick(String name, String other, String gender);

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'Count the goals with {name}!'**
  String castCountGoals(String name);

  /// The same line about another character, when the child plays as someone other than Yako. gender is girl or boy; when two characters do something together it is girl only if both are girls.
  ///
  /// In en, this message translates to:
  /// **'{name} tidies up'**
  String castTidyTitle(String name, String gender);

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'Help {name} put the toys away!'**
  String castHelpTidy(String name);

  /// The same line about another character, when the child plays as someone other than Yako.
  ///
  /// In en, this message translates to:
  /// **'Thank you, {name}! Reading together is cosy.'**
  String castThankYou(String name);

  /// The same line about another character, when the child plays as someone other than Yako. gender is girl or boy; when two characters do something together it is girl only if both are girls.
  ///
  /// In en, this message translates to:
  /// **'{name} has cookies. What should {gender, select, girl{she} other{he}} do?'**
  String castHasCookies(String name, String gender);

  /// The same line about another character, when the child plays as someone other than Yako. gender is girl or boy; when two characters do something together it is girl only if both are girls.
  ///
  /// In en, this message translates to:
  /// **'{name} helps carry the food.'**
  String castCarriesFood(String name, String gender);

  /// Asked aloud when the child picks the main character.
  ///
  /// In en, this message translates to:
  /// **'Who do you want to be?'**
  String get heroTitle;

  /// Label of the button that confirms the main character.
  ///
  /// In en, this message translates to:
  /// **'Play with {name}'**
  String heroConfirm(String name);

  /// Label of the home screen button that opens the character picker.
  ///
  /// In en, this message translates to:
  /// **'Change my character'**
  String get heroChange;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
