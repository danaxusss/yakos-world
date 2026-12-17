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
}
