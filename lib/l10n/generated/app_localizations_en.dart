// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Yako\'s World';

  @override
  String get homeGreeting => 'Hello! I\'m Yako. Let\'s play!';

  @override
  String get letterSoundsTitle => 'Letter sounds';

  @override
  String letterSoundsInstruction(String sound) {
    return 'Find the letter that says $sound.';
  }

  @override
  String tryAgainHint(String sound) {
    return 'Listen again: $sound.';
  }

  @override
  String get praiseGreat => 'Great job!';

  @override
  String get praiseWellDone => 'Well done!';

  @override
  String get praiseYouFoundIt => 'You found it!';

  @override
  String letterSaysWord(String letter, String word) {
    return '$letter as in $word';
  }

  @override
  String get trafficJamTitle => 'Traffic jam';

  @override
  String get trafficJamInstruction =>
      'Slide the cars and trucks to let the red car out!';

  @override
  String get trafficJamPickLevel => 'Pick a puzzle!';

  @override
  String get trafficJamLocked => 'Solve the puzzle before this one first.';

  @override
  String get trafficJamSolved => 'The red car is out! Well done!';

  @override
  String trafficJamLevel(int number) {
    return 'Puzzle $number';
  }

  @override
  String get trafficJamUndo => 'Undo';

  @override
  String get trafficJamRestart => 'Start again';

  @override
  String get trafficJamHint => 'Show me a move';

  @override
  String get trafficJamLevels => 'All puzzles';

  @override
  String get trafficJamNext => 'Next puzzle';

  @override
  String get fourInARowTitle => 'Four in a row';

  @override
  String get fourInARowInstruction =>
      'You are the star, Yako is the moon. Tap a column to drop a disc. Make four in a row!';

  @override
  String get fourInARowYouWin => 'Four stars in a row! You win!';

  @override
  String get fourInARowGoodGame => 'Good game! Let\'s play again!';

  @override
  String fourInARowColumn(int number) {
    return 'Column $number';
  }

  @override
  String get spotDiffTitle => 'Spot the difference';

  @override
  String get spotDiffInstruction =>
      'The two pictures are almost the same. Tap what is different!';

  @override
  String get spotDiffFound => 'Well spotted!';

  @override
  String get spotDiffAllFound => 'You found every difference!';

  @override
  String get spotDiffFirstGrid => 'First picture';

  @override
  String get spotDiffSecondGrid => 'Second picture';

  @override
  String get spotDiffCell => 'Look here';

  @override
  String get codeTitle => 'Colour code';

  @override
  String get codeInstruction =>
      'Yako hid a secret colour code. Pick a colour for each place, then press the tick. A star means right colour, right place. A circle means right colour, wrong place.';

  @override
  String get codeKeepGoing => 'Look at the stars and circles, and try again!';

  @override
  String get codeHint => 'Here is a clue! One colour is already in its place.';

  @override
  String get codeSolved => 'You cracked the code!';

  @override
  String get codeCheck => 'Check my code';

  @override
  String get codeEmptySlot => 'Empty place';

  @override
  String get codeStar => 'Right colour, right place';

  @override
  String get codeCircle => 'Right colour, wrong place';

  @override
  String get connectDotsTitle => 'Connect the dots';

  @override
  String get connectDotsInstruction =>
      'Tap the dots in order: one, two, three… What will you draw?';

  @override
  String connectDotsDot(String number) {
    return 'Dot $number';
  }

  @override
  String get towerTitle => 'Stack the tower';

  @override
  String get towerCopyInstruction =>
      'Move the discs so the pegs look like the little picture.';

  @override
  String get towerMoveInstruction =>
      'Move the whole tower to the peg with the star. One disc at a time, and never a big disc on a small one.';

  @override
  String get towerTooBig => 'Oops! A big disc can\'t go on a small one.';

  @override
  String get towerBuilt => 'You did it! Just like the picture!';

  @override
  String towerPeg(String number) {
    return 'Peg $number';
  }

  @override
  String get towerGoal => 'The tower to build';

  @override
  String get noorNamesTitle => 'The beautiful names of Allah';

  @override
  String get noorNamesInstruction =>
      'Tap each gift to discover a beautiful name of Allah!';

  @override
  String get noorNamesDone => 'Well done! You found every beautiful name.';

  @override
  String get buildWordTitle => 'Build the word';

  @override
  String get buildWordInstruction => 'Join the letters to build the word.';

  @override
  String get buildWordDrop => 'Drop the letter here';

  @override
  String get tifinaghTitle => 'Tifinagh letters';

  @override
  String get tifinaghInstruction =>
      'Drag each Tifinagh letter to the letter that sounds the same.';

  @override
  String get rhymesTitle => 'Rhymes';

  @override
  String get rhymesPick => 'Pick a rhyme, and we\'ll read it together!';

  @override
  String get rhymesTapLine => 'Lovely! Tap a line to hear it again.';

  @override
  String get booksTitle => 'Picture books';

  @override
  String get booksPick => 'Pick a book!';

  @override
  String bookWrittenBy(String names) {
    return 'Written by $names';
  }

  @override
  String bookIllustratedBy(String names) {
    return 'Pictures by $names';
  }

  @override
  String bookTranslatedBy(String names) {
    return 'Translated by $names';
  }

  @override
  String bookLicence(String publisher, String licence) {
    return '$publisher. Licence: $licence';
  }

  @override
  String get letterMatchMedialInstruction =>
      'Drag each letter to its shape in the middle of a word.';

  @override
  String get letterMatchFinalInstruction =>
      'Drag each letter to its shape at the end of a word.';

  @override
  String get noorPillarsTitle => 'Five pillars';

  @override
  String get noorPillarsInstruction =>
      'Listen to Yako and tap the right pillar of Islam.';

  @override
  String get noorRamadanTitle => 'Ramadan and Eid';

  @override
  String get noorRamadanInstruction =>
      'Ramadan is here! Listen to Yako and tap the right picture.';

  @override
  String get noorCreationTitle => 'Allah\'s creation';

  @override
  String get noorCreationInstruction =>
      'Tap each gift to discover what Allah created!';

  @override
  String get noorCreationDone =>
      'You found them all! Alhamdulillah for all these blessings!';

  @override
  String noorFoundCount(int found, int total) {
    return '$found of $total found';
  }

  @override
  String get valuesFeelingsTitle => 'How does Yako feel?';

  @override
  String get valuesFeelingsQuestion => 'Look at Yako. How does he feel?';

  @override
  String get valuesFeelingsPraise => 'Yes! You know how Yako feels.';

  @override
  String get valuesMannersTitle => 'Magic words';

  @override
  String get valuesMannersQuestion => 'What do you say?';

  @override
  String get valuesMannersPraise => 'Yes! What lovely manners!';

  @override
  String get valuesLookAgain => 'Hmm, let\'s look again.';

  @override
  String get valuesHelpingTitle => 'Helping hands';

  @override
  String get valuesHelpingToysInstruction =>
      'Let\'s tidy up the toys! What comes first?';

  @override
  String get valuesHelpingTableInstruction =>
      'Let\'s set the table for the family! What comes first?';

  @override
  String get valuesHelpingPlantInstruction =>
      'Let\'s water the plant! What comes first?';

  @override
  String get valuesHelpingShareInstruction =>
      'Let\'s share a snack with a friend! What comes first?';

  @override
  String get babyAnimalsTitle => 'Baby animals';

  @override
  String babyAnimalsMother(String baby) {
    return '$baby is looking for its mummy. Where is she?';
  }

  @override
  String babyAnimalsHome(String animal) {
    return 'Where does $animal live?';
  }

  @override
  String get sortItTitle => 'Sort it';

  @override
  String get sortItByColor =>
      'Put each one in the basket with the same colour!';

  @override
  String get sortItByShape => 'Put each one in the basket with the same shape!';

  @override
  String sortItBasket(String name) {
    return '$name basket';
  }

  @override
  String get colouringTitle => 'Colouring';

  @override
  String get colouringInstruction =>
      'Pick a colour, then tap the picture to colour it in!';

  @override
  String get colouringPick => 'Choose a picture!';

  @override
  String get colouringNext => 'Next picture';

  @override
  String colouringPictureNumber(int number) {
    return 'Picture $number';
  }

  @override
  String get colouringPicture => 'Picture to colour';

  @override
  String get subtractTitle => 'Take away';

  @override
  String get subtractInstruction =>
      'Some shells rolled away. How many are left?';

  @override
  String differenceAnswer(int total, int taken, int left) {
    return '$total take away $taken leaves $left!';
  }

  @override
  String get clockTitle => 'What time is it?';

  @override
  String get clockInstruction => 'Look at the clock. What time is it?';

  @override
  String clockOClock(String hour) {
    return 'It\'s $hour o\'clock!';
  }

  @override
  String clockHalfPast(String hour) {
    return 'It\'s half past $hour!';
  }

  @override
  String get dirhamTitle => 'Dirham shop';

  @override
  String get dirhamInstruction => 'How many dirhams are there?';

  @override
  String dirhamCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dirhams!',
      one: 'One dirham!',
    );
    return '$_temp0';
  }

  @override
  String get dirhamSymbol => 'DH';

  @override
  String get stickerBookTitle => 'My stickers';

  @override
  String get stickerBookIntro =>
      'Here are your stickers! Finish a game to win a new one.';

  @override
  String get friendKiki => 'Kiki';

  @override
  String get friendKikiHello =>
      'Hello! I\'m Kiki the parrot. I repeat every sound. Let\'s play with letters!';

  @override
  String get friendJamal => 'Jamal';

  @override
  String get friendJamalHello =>
      'Salam! I\'m Jamal the camel. Let\'s count together!';

  @override
  String get friendQonfod => 'Qonfod';

  @override
  String get friendQonfodHello =>
      'Hi! I\'m Qonfod the hedgehog. I love puzzles!';

  @override
  String get friendBip => 'Bip';

  @override
  String get friendBipHello => 'Beep beep! I\'m Bip. Tell me where to go!';

  @override
  String get friendBellarej => 'Bellarej';

  @override
  String get friendBellarejHello =>
      'Hello! I\'m Bellarej the stork. Come and meet the animals!';

  @override
  String get friendMimi => 'Mimi';

  @override
  String get friendMimiHello => 'Meow! I\'m Mimi. Let\'s make music!';

  @override
  String get friendTala => 'Tala';

  @override
  String get friendTalaHello =>
      'Hi! I\'m Tala the chameleon. Tap me and I change colour!';

  @override
  String get friendSalma => 'Salma';

  @override
  String get friendSalmaHello =>
      'Peace be upon you! I\'m Salma the dove. Let\'s be kind together.';

  @override
  String get dotsGameTitle => 'The dots game';

  @override
  String dotsGameInstruction(String letter) {
    return 'Add the dots to make $letter';
  }

  @override
  String dotsGameMadeOther(String letter) {
    return 'This is $letter';
  }

  @override
  String dotsGameChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dots',
      one: 'One dot',
    );
    return '$_temp0';
  }

  @override
  String get dotsGameAbove => 'Above the letter';

  @override
  String get dotsGameBelow => 'Below the letter';

  @override
  String get harakatTitle => 'Short vowels';

  @override
  String harakatInstruction(String sound) {
    return 'Find $sound.';
  }

  @override
  String get celebration => 'Hooray! You did it!';

  @override
  String get homeButton => 'Home';

  @override
  String get repeatButton => 'Say it again';

  @override
  String get playAgainButton => 'Play again';

  @override
  String get parentGateHint => 'Grown-ups: press and hold for 3 seconds';

  @override
  String get parentAreaTitle => 'Parent area';

  @override
  String get languageSetting => 'Language';

  @override
  String get draftContentNote =>
      'Letter sounds use a computer voice until the recorded voice is ready.';

  @override
  String get welcomeTitle => 'Welcome to Yako\'s World';

  @override
  String get welcomeBody =>
      'Choose a language, then add the child who will play.';

  @override
  String get addChild => 'Add a child';

  @override
  String get editChild => 'Edit child';

  @override
  String get childName => 'First name or nickname';

  @override
  String get ageBandSetting => 'Age';

  @override
  String get ageBandLittleExplorers => '2–3 years: Little Explorers';

  @override
  String get ageBandCuriousMinds => '3–4 years: Curious Minds';

  @override
  String get ageBandYoungLearners => '4–6 years: Young Learners';

  @override
  String get ageBandBrightStars => '6–8 years: Bright Stars';

  @override
  String get avatarSetting => 'Picture';

  @override
  String get saveButton => 'Save';

  @override
  String get deleteButton => 'Delete';

  @override
  String get cancelButton => 'Cancel';

  @override
  String deleteChildTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get deleteChildBody =>
      'This deletes the child\'s progress on this device.';

  @override
  String get childrenSetting => 'Children';

  @override
  String get maxChildrenNote => 'You can add up to 6 children.';

  @override
  String get whoIsPlaying => 'Who is playing?';

  @override
  String get toddlerModeNote =>
      'Ages 2–3 play in toddler mode: every tap is a good tap.';

  @override
  String get islandLetters => 'Alphabet Meadow';

  @override
  String get islandNumbers => 'Number Beach';

  @override
  String get islandLogic => 'Logic Forest';

  @override
  String get islandRobots => 'Robot Workshop';

  @override
  String get islandZoo => 'Discovery Zoo';

  @override
  String get islandMusic => 'Music Studio';

  @override
  String get islandArt => 'Art Corner';

  @override
  String get islandValues => 'Values House';

  @override
  String get islandNoor => 'Noor Garden';

  @override
  String get islandComingSoon =>
      'This island is still growing. Come back soon!';

  @override
  String get musicPadTitle => 'Make music';

  @override
  String get musicPadInstruction => 'Tap the bars and the drum to make music!';

  @override
  String musicBarLabel(int number) {
    return 'Bar $number';
  }

  @override
  String get musicDrum => 'Drum';

  @override
  String get musicBell => 'Bell';

  @override
  String get musicShaker => 'Shaker';

  @override
  String get echoTitle => 'Copy the tune';

  @override
  String get echoInstruction => 'Listen to Yako, then play the same notes.';

  @override
  String get echoYourTurn => 'Your turn!';

  @override
  String get echoListenAgain => 'Listen again.';

  @override
  String get drawingTitle => 'Draw';

  @override
  String get drawingInstruction => 'Pick a colour and draw with your finger!';

  @override
  String get drawingPaper => 'Drawing paper';

  @override
  String get drawingUndo => 'Undo';

  @override
  String get drawingClear => 'Clean the paper';

  @override
  String get drawingThin => 'Thin brush';

  @override
  String get drawingThick => 'Thick brush';

  @override
  String get drawingEraser => 'Eraser';

  @override
  String get zooTitle => 'Animal sounds';

  @override
  String zooInstruction(String sound) {
    return 'Who says $sound?';
  }

  @override
  String get colorsTitle => 'Find the colour';

  @override
  String whereIs(String thing) {
    return 'Where is $thing?';
  }

  @override
  String get memoryTitle => 'Memory match';

  @override
  String get memoryInstruction => 'Find two cards that are the same.';

  @override
  String get countingTitle => 'Count the fish';

  @override
  String get countingInstruction => 'How many fish?';

  @override
  String fishCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fish!',
      one: 'One fish!',
    );
    return '$_temp0';
  }

  @override
  String get parentChallengeTitle => 'For grown-ups';

  @override
  String parentChallengeQuestion(String a, String b) {
    return 'What is $a plus $b?';
  }

  @override
  String numberWord(String n) {
    String _temp0 = intl.Intl.selectLogic(n, {
      '2': 'two',
      '3': 'three',
      '4': 'four',
      '5': 'five',
      '6': 'six',
      '7': 'seven',
      '8': 'eight',
      '9': 'nine',
      'other': '$n',
    });
    return '$_temp0';
  }

  @override
  String get playSettings => 'Play settings';

  @override
  String get dailyLimitSetting => 'Daily play time';

  @override
  String get dailyLimitNote =>
      'When time is up, Yako says goodbye and goes to sleep.';

  @override
  String get limitByAge => 'By age (20 or 30 min)';

  @override
  String get noLimit => 'No limit';

  @override
  String minutes(int count) {
    return '$count min';
  }

  @override
  String get noorGardenSetting => 'Noor Garden';

  @override
  String get noorGardenNote => 'Islamic stories, du\'a and short surahs.';

  @override
  String get allGamesSetting => 'Games for every age';

  @override
  String get allGamesNote =>
      'Show all games, not only the ones for your child\'s age.';

  @override
  String get soundSetting => 'Voice and sounds';

  @override
  String get highContrastSetting => 'High contrast';

  @override
  String get sleepGoodbye =>
      'Yako is sleepy. Time to play outside! See you tomorrow.';

  @override
  String get moreTimeHint =>
      'Grown-ups: hold for 3 seconds to give 10 more minutes';

  @override
  String get progressTitle => 'Progress';

  @override
  String get progressNote => 'Play time and skills for each child';

  @override
  String get noChildrenYet => 'No children yet.';

  @override
  String get progressPrivacyNote =>
      'This progress is stored only on this device.';

  @override
  String playTimeSummary(int today, int week) {
    return 'Today: $today min · This week: $week min';
  }

  @override
  String skillsMastered(int count) {
    return 'Mastered ($count)';
  }

  @override
  String skillsPractising(int count) {
    return 'Practising ($count)';
  }

  @override
  String skillKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'letter_sound': 'Letter sound',
      'count': 'Counting',
      'other': 'Skill',
    });
    return '$_temp0';
  }

  @override
  String get spellItTitle => 'Spell it';

  @override
  String get spellItInstruction =>
      'Put the letters in order to spell the word.';

  @override
  String get letterMatchTitle => 'Big and small letters';

  @override
  String get letterMatchInstruction =>
      'Drag each big letter to its small letter.';

  @override
  String get letterMatchTapInstruction => 'Tap a letter to send it home.';

  @override
  String get addingTitle => 'Add the shells';

  @override
  String get addingInstruction => 'How many shells in all?';

  @override
  String sumAnswer(int a, int b, int total) {
    return '$a and $b make $total!';
  }

  @override
  String get findNumberTitle => 'Find the number';

  @override
  String findNumberInstruction(int number) {
    return 'Find the number $number.';
  }

  @override
  String get nextNumberTitle => 'What comes next?';

  @override
  String get nextNumberInstruction => 'Which number comes next?';

  @override
  String get patternsTitle => 'Patterns';

  @override
  String get patternsInstruction => 'Which one comes next?';

  @override
  String get oddOneOutTitle => 'Odd one out';

  @override
  String get oddOneOutInstruction => 'Which one is different?';

  @override
  String get bigAndSmallTitle => 'Big and small';

  @override
  String get sizeBiggestInstruction => 'Tap the biggest one.';

  @override
  String get sizeSmallestInstruction => 'Tap the smallest one.';

  @override
  String get colorRed => 'Red';

  @override
  String get colorBlue => 'Blue';

  @override
  String get colorYellow => 'Yellow';

  @override
  String get colorGreen => 'Green';

  @override
  String get moreOrFewerTitle => 'More or fewer';

  @override
  String get compareMoreInstruction => 'Which has more starfish?';

  @override
  String get compareFewerInstruction => 'Which has fewer starfish?';

  @override
  String get tracingNumbersTitle => 'Trace the numbers';

  @override
  String get tracingInstruction => 'Follow the dots with your finger.';

  @override
  String get robotDriveTitle => 'Drive Bip';

  @override
  String get robotDriveInstruction =>
      'Help Bip reach the star. Tap an arrow to move.';

  @override
  String get robotPlanTitle => 'Plan Bip\'s path';

  @override
  String get robotPlanInstruction =>
      'Put the arrows in order, then press play.';

  @override
  String get robotFixTitle => 'Fix Bip\'s path';

  @override
  String get robotFixInstruction =>
      'One arrow is wrong. Tap it to turn it, then press play.';

  @override
  String get robotPlayButton => 'Play';

  @override
  String get robotTryAgain => 'Almost! Let\'s try again.';

  @override
  String get robotUp => 'Up';

  @override
  String get robotDown => 'Down';

  @override
  String get robotLeft => 'Left';

  @override
  String get robotRight => 'Right';

  @override
  String get tracingLettersTitle => 'Trace the letters';

  @override
  String get blendingTitle => 'Blend the sounds';

  @override
  String blendingInstruction(String sound) {
    return 'Listen: $sound. Which word is it?';
  }

  @override
  String get rhymePairsTitle => 'Rhyme pairs';

  @override
  String get rhymePairsInstruction => 'Tap two pictures that rhyme.';

  @override
  String get rhymePairsMatch => 'They rhyme!';

  @override
  String get rhymePairsNoMatch => 'Hmm, these two do not rhyme. Listen again.';

  @override
  String get sightWordsTitle => 'Tricky words';

  @override
  String sightWordsInstruction(String sound) {
    return 'Find the word $sound.';
  }

  @override
  String get syllablesTitle => 'Syllables';

  @override
  String syllablesInstruction(String sound) {
    return 'Find the syllable $sound.';
  }

  @override
  String get soundEffectsSetting => 'Sound effects';

  @override
  String get musicSetting => 'Background music';

  @override
  String get shapeHuntTitle => 'Shapes hunt';

  @override
  String get findCircleInstruction => 'Find the circle.';

  @override
  String get findSquareInstruction => 'Find the square.';

  @override
  String get findTriangleInstruction => 'Find the triangle.';

  @override
  String get findStarInstruction => 'Find the star.';

  @override
  String get findHeartInstruction => 'Find the heart.';

  @override
  String get shapeCircle => 'Circle';

  @override
  String get shapeSquare => 'Square';

  @override
  String get shapeTriangle => 'Triangle';

  @override
  String get shapeStar => 'Star';

  @override
  String get shapeHeart => 'Heart';

  @override
  String get noorSurahsTitle => 'Short surahs';

  @override
  String get noorSurahsInstruction =>
      'Choose a surah. Listen, then say it after the reciter.';

  @override
  String get noorSurahDone => 'Masha\'Allah! You listened to the whole surah.';

  @override
  String get noorRepeatOn => 'Repeat after me: on';

  @override
  String get noorRepeatOff => 'Repeat after me: off';

  @override
  String get noorRecitationPending =>
      'The recorded Warsh recitation is coming soon. Until then, read along with your child.';

  @override
  String get backButton => 'Back';

  @override
  String get playButton => 'Play';

  @override
  String get pauseButton => 'Pause';

  @override
  String get noorWuduTitle => 'Wudu steps';

  @override
  String get noorWuduInstruction =>
      'Let\'s make wudu! Tap the step that comes next.';

  @override
  String get noorSalahTitle => 'Salah positions';

  @override
  String get noorSalahInstruction =>
      'Let\'s pray one rak\'ah! Tap the position that comes next.';

  @override
  String get sequenceWhatNext => 'Hmm, what comes next?';

  @override
  String get noorDuaTitle => 'Daily du\'a';

  @override
  String get noorDuaInstruction =>
      'Listen to Yako\'s du\'a. When do we say it? Tap the picture.';

  @override
  String get nextButton => 'Next';

  @override
  String get noorKindTitle => 'Kind choices';

  @override
  String get kindPraise => 'That is kind! Masha\'Allah!';

  @override
  String get kindThinkAgain => 'Hmm, how would they feel? Look again.';

  @override
  String get animCousinFati => 'Fati';

  @override
  String get animCousinJasmine => 'Jasmine';

  @override
  String get animCousinJawhar => 'Jawhar';

  @override
  String get animCousinLyna => 'Lyna';

  @override
  String get storyIslandName => 'Story Tree';

  @override
  String get storyFatiAppleTitle => 'Fati\'s apple';

  @override
  String get storyJawharBallTitle => 'Jawhar\'s ball';

  @override
  String get storyJasmineTidyTitle => 'Jasmine tidies up';

  @override
  String get storyRamadanTitle => 'Lantern night';

  @override
  String get storyKindPraise => 'How kind!';

  @override
  String get storyThinkAgain => 'Hmm. Which is kinder?';

  @override
  String get storyKindShown => 'Let\'s be kind, like this!';

  @override
  String get storyGoodChoice => 'Good choice!';

  @override
  String get storyTheEnd => 'The end! What a lovely story.';

  @override
  String get storyOptionShare => 'Share';

  @override
  String get storyOptionKeep => 'Keep it all';

  @override
  String get storyOptionWalkAway => 'Walk away';

  @override
  String get storyOptionGiveTurn => 'Give a turn';

  @override
  String get storyOptionKeepPlaying => 'Keep playing';

  @override
  String get storyOptionTidy => 'Tidy up';

  @override
  String get storyOptionRedBook => 'Red book';

  @override
  String get storyOptionBlueBook => 'Blue book';

  @override
  String get storyOptionGreenBook => 'Green book';

  @override
  String get storyNameYako => 'Yako';

  @override
  String get storyNameFati => 'Fati';

  @override
  String get storyNameJasmine => 'Jasmine';

  @override
  String get storyNameLyna => 'Lyna';

  @override
  String get storyNameJawhar => 'Jawhar';

  @override
  String get storyFatiApple1 => 'Fati has a big red apple.';

  @override
  String get storyFatiApple2 => 'Yako is hungry. His tummy rumbles!';

  @override
  String get storyFatiApple3 => 'What should Fati do?';

  @override
  String get storyFatiApple4 => 'Let\'s cut it. Count the pieces!';

  @override
  String get storyFatiApple5 => 'Yako and Fati eat together. Yum!';

  @override
  String get storyFatiApple6 => 'Sharing makes everyone happy!';

  @override
  String get storyJawharBall1 => 'Jawhar loves to play football.';

  @override
  String get storyJawharBall2 => 'Fati wants a turn too.';

  @override
  String get storyJawharBall3 => 'What should Jawhar do?';

  @override
  String get storyJawharBall4 => 'Kick, Fati! Then it is Jawhar\'s turn.';

  @override
  String get storyJawharBall5 => 'Count the goals with Jawhar!';

  @override
  String get storyJawharBall6 => 'Taking turns is more fun!';

  @override
  String get storyJasmineTidy1 => 'Oh no! Toys everywhere!';

  @override
  String get storyJasmineTidy2 => 'What should Jasmine do?';

  @override
  String get storyJasmineTidy3 => 'Help Jasmine put the toys away!';

  @override
  String get storyJasmineTidy4 => 'All tidy! Now it is story time.';

  @override
  String get storyJasmineTidy5 => 'Which book shall we read?';

  @override
  String get storyJasmineTidy6 =>
      'Thank you, Jasmine! Reading together is cosy.';

  @override
  String get storyRamadan1 => 'Look at the moon. It is Ramadan!';

  @override
  String get storyRamadan2 => 'Light the lanterns! Count them.';

  @override
  String get storyRamadan3 => 'The sun sets. Time for iftar!';

  @override
  String get storyRamadan4 => 'Jasmine has cookies. What should she do?';

  @override
  String get storyRamadan5 => 'Jawhar helps carry the food.';

  @override
  String get storyRamadan6 => 'Together they make du\'a. Ramadan Kareem!';

  @override
  String get gamesALetterBalloonsTitle => 'Letter balloons';

  @override
  String gamesABalloonsInstruction(String sound) {
    return 'Pop the balloons that say: $sound';
  }

  @override
  String get gamesAFirstSoundTitle => 'First sound';

  @override
  String gamesAFirstSoundInstruction(String sound) {
    return 'What starts with $sound?';
  }

  @override
  String get gamesAFeedCamelTitle => 'Feed Jamal';

  @override
  String gamesAFeedCamelInstruction(int count) {
    return 'Jamal wants dates! Give him $count.';
  }

  @override
  String get gamesAFeedCamelYum => 'Yum! Thank you!';

  @override
  String get gamesAFeedCamelMore => 'More, please!';

  @override
  String get gamesAFeedCamelLess => 'Oh, too many!';

  @override
  String get gamesAGiveButton => 'Give';

  @override
  String get gamesANumberTrainTitle => 'Number train';

  @override
  String get gamesANumberTrainInstruction => 'Which number is missing?';

  @override
  String get gamesAShadowTitle => 'Find the shadow';

  @override
  String get gamesAMissingTitle => 'What\'s missing?';

  @override
  String get gamesAMissingLook => 'Look closely!';

  @override
  String get sunMoonTitle => 'Sun and moon letters';

  @override
  String get sunMoonInstruction =>
      'Can you hear the lam? Put the word with the moon. You can\'t hear it? Put it with the sun.';

  @override
  String get sunMoonHint => 'Listen carefully! Can you hear the lam?';

  @override
  String get gamesBHomesTitle => 'Where do I live?';

  @override
  String get gamesBHomesInstruction => 'Where does it live?';

  @override
  String get gamesBHidingTitle => 'Who\'s hiding?';

  @override
  String get gamesBHidingInstruction => 'Who is hiding? Listen!';

  @override
  String get gamesBLoudQuietTitle => 'Loud and quiet';

  @override
  String get gamesBLoud => 'Loud!';

  @override
  String get gamesBQuiet => 'Quiet!';

  @override
  String get gamesBLoudQuietListen => 'Listen, then play it on the drums!';

  @override
  String get gamesBStampTitle => 'Stamp a picture';

  @override
  String get gamesBStampInstruction => 'Pick a stamp, then tap the picture!';

  @override
  String get gamesBStampBackground => 'Change the background';

  @override
  String get gamesBRobotCollectTitle => 'Collect the stars';

  @override
  String get gamesBRobotCollectInstruction =>
      'Pick up all the stars, then press play.';

  @override
  String get gamesBDeedsTitle => 'Good deeds';

  @override
  String get gamesBDeedsQuestion => 'What good deed do you see?';

  @override
  String get gamesBDeedsPraise => 'Yes! That\'s a good deed!';

  @override
  String get scratchTitle => 'Scratch and find';

  @override
  String get scratchInstruction =>
      'Rub the colours away to find the hidden animal!';

  @override
  String get copyPatternTitle => 'Copy the pattern';

  @override
  String get copyPatternInstruction =>
      'Make the same picture! Pick a colour, then tap a square.';

  @override
  String get copyPatternModel => 'The picture to copy';

  @override
  String get copyPatternAlmost => 'Almost! Try the empty ones again.';

  @override
  String get copyTrainTitle => 'Train from memory';

  @override
  String get copyTrainLook => 'Look at the train! Remember its colours.';

  @override
  String get copyTrainInstruction => 'Now build the same train!';

  @override
  String get copyTrainLookAgain => 'Look again';

  @override
  String get placesTitle => 'Where is it?';

  @override
  String get placesAskOn => 'Which one is on the crate?';

  @override
  String get placesAskUnder => 'Which one is under the crate?';

  @override
  String get placesAskIn => 'Which one is in the crate?';

  @override
  String get placesAskNextTo => 'Which one is next to the crate?';

  @override
  String get placesOn => 'On the crate!';

  @override
  String get placesUnder => 'Under the crate!';

  @override
  String get placesIn => 'In the crate!';

  @override
  String get placesNextTo => 'Next to the crate!';

  @override
  String get creditsTitle => 'Credits';

  @override
  String get creditsNote =>
      'Yako\'s World is free and open. It uses these free sounds, fonts and texts. Thank you to everyone who shared them.';

  @override
  String get tictactoeTitle => 'Play with Yako';

  @override
  String get tictactoeInstruction =>
      'You are the star, Yako is the moon. Put three stars in a row!';

  @override
  String get tictactoeYouWin => 'Three stars in a row! You win!';

  @override
  String get tictactoeGoodGame => 'Good game! Again?';

  @override
  String get tictactoeStar => 'Star';

  @override
  String get tictactoeMoon => 'Moon';

  @override
  String get tictactoeEmpty => 'Empty square';

  @override
  String get fairShareTitle => 'Fair share';

  @override
  String get fairShareInstruction =>
      'Share all the dates. Every friend gets the same!';

  @override
  String fairShareEveryoneHas(int count) {
    return 'Everyone has $count!';
  }

  @override
  String get fairShareFair => 'That\'s fair!';

  @override
  String get fairShareIsItFair => 'Hmm, is it fair?';

  @override
  String get fairSharePlate => 'Give a date';

  @override
  String get fairShareTakeBack => 'Put the date back';

  @override
  String get balanceTitle => 'Balance the scale';

  @override
  String balanceInstruction(int count) {
    return 'Make the scale level! The basket weighs $count.';
  }

  @override
  String get balanceTooHeavy => 'Too heavy! Take one off.';

  @override
  String balanceThatMakes(int count) {
    return 'That makes $count!';
  }

  @override
  String balanceWeight(int count) {
    return 'Weight $count';
  }

  @override
  String get privacyTitle => 'Privacy policy';

  @override
  String get songBoxTitle => 'Song box';

  @override
  String get songBoxInstruction =>
      'Tap a picture to hear a song! Tap it again to stop.';

  @override
  String get kidLockSetting => 'Kid lock on this computer';

  @override
  String get kidLockNote =>
      'Full screen. The Windows key, Alt+Tab and Task Manager are blocked. Alt+F4 still closes the app.';

  @override
  String get closeAppButton => 'Close Yako\'s World';

  @override
  String get pointerSizeSetting => 'Mouse pointer size';

  @override
  String get pointerSizeNote =>
      'A bigger pointer is easier for little ones to follow.';

  @override
  String get pointerNormal => 'Normal';

  @override
  String get pointerBig => 'Big';

  @override
  String get pointerBigger => 'Bigger';

  @override
  String get pointerHuge => 'Huge';

  @override
  String get tvTitle => 'Yako TV';

  @override
  String get tvPick => 'Pick a video to watch!';

  @override
  String get tvTimeUp => 'TV time is over for today. Let\'s play a game!';

  @override
  String get tvCantPlay =>
      'Oh! This video won\'t play. Let\'s pick another one.';

  @override
  String get tvPlay => 'Play';

  @override
  String get tvPause => 'Pause';

  @override
  String get tvBack => 'Back to the videos';

  @override
  String get tvSettingsNote => 'Videos and watch time';

  @override
  String get tvShowSetting => 'Show Yako TV to my child';

  @override
  String get tvLimitSetting => 'TV time per day';

  @override
  String get tvLimitNote =>
      'For each child. It is part of the daily play time.';

  @override
  String get tvLimitByAge => 'By age (10 or 15 min)';

  @override
  String get tvYourVideos => 'Your videos';

  @override
  String get tvIncludedVideos => 'Included videos';

  @override
  String get tvAddVideos => 'Add videos';

  @override
  String get tvAdding => 'Copying…';

  @override
  String get tvAddNote =>
      'Choose MP4 videos on this device. They are copied into the app, play without internet and never leave the device.';

  @override
  String tvAddFailed(String names) {
    return 'Could not add: $names. Use MP4 files and check the free space.';
  }

  @override
  String get tvPickerFailed => 'The file window could not open.';

  @override
  String tvMegabytes(int size) {
    return '$size MB';
  }

  @override
  String get tvRename => 'Rename video';

  @override
  String tvDeleteTitle(String title) {
    return 'Delete $title?';
  }

  @override
  String get tvDeleteNote =>
      'It is removed from Yako TV. Your original file stays where it is.';

  @override
  String castHello(String name) {
    return 'Hello! I\'m $name. Let\'s play!';
  }

  @override
  String castFourInARow(String name) {
    return 'You are the star, $name is the moon. Tap a column to drop a disc. Make four in a row!';
  }

  @override
  String castCode(String name, String gender) {
    return '$name hid a secret colour code. Pick a colour for each place, then press the tick. A star means right colour, right place. A circle means right colour, wrong place.';
  }

  @override
  String castPlayWith(String name) {
    return 'Play with $name';
  }

  @override
  String castTicTacToe(String name) {
    return 'You are the star, $name is the moon. Put three stars in a row!';
  }

  @override
  String castEcho(String name) {
    return 'Listen to $name, then play the same notes.';
  }

  @override
  String castSleepy(String name, String gender) {
    return '$name is sleepy. Time to play outside! See you tomorrow.';
  }

  @override
  String castPillars(String name) {
    return 'Listen to $name and tap the right pillar of Islam.';
  }

  @override
  String castRamadan(String name) {
    return 'Ramadan is here! Listen to $name and tap the right picture.';
  }

  @override
  String castDua(String name) {
    return 'Listen to $name\'s du\'a. When do we say it? Tap the picture.';
  }

  @override
  String castFeelsTitle(String name, String gender) {
    return 'How does $name feel?';
  }

  @override
  String castFeels(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'she',
      'other': 'he',
    });
    return 'Look at $name. How does $_temp0 feel?';
  }

  @override
  String castAppleTitle(String name) {
    return '$name\'s apple';
  }

  @override
  String castHasApple(String name) {
    return '$name has a big red apple.';
  }

  @override
  String castHungry(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'Her',
      'other': 'His',
    });
    return '$name is hungry. $_temp0 tummy rumbles!';
  }

  @override
  String castWhatToDo(String name, String gender) {
    return 'What should $name do?';
  }

  @override
  String castEatTogether(String name, String other, String gender) {
    return '$name and $other eat together. Yum!';
  }

  @override
  String castBallTitle(String name) {
    return '$name\'s ball';
  }

  @override
  String castLovesFootball(String name, String gender) {
    return '$name loves to play football.';
  }

  @override
  String castWantsTurn(String name, String gender) {
    return '$name wants a turn too.';
  }

  @override
  String castKick(String name, String other, String gender) {
    return 'Kick, $name! Then it is $other\'s turn.';
  }

  @override
  String castCountGoals(String name) {
    return 'Count the goals with $name!';
  }

  @override
  String castTidyTitle(String name, String gender) {
    return '$name tidies up';
  }

  @override
  String castHelpTidy(String name) {
    return 'Help $name put the toys away!';
  }

  @override
  String castThankYou(String name) {
    return 'Thank you, $name! Reading together is cosy.';
  }

  @override
  String castHasCookies(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'she',
      'other': 'he',
    });
    return '$name has cookies. What should $_temp0 do?';
  }

  @override
  String castCarriesFood(String name, String gender) {
    return '$name helps carry the food.';
  }

  @override
  String get heroTitle => 'Who do you want to be?';

  @override
  String heroConfirm(String name) {
    return 'Play with $name';
  }

  @override
  String get heroChange => 'Change my character';
}
