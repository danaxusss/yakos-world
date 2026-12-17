// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Le monde de Yako';

  @override
  String get homeGreeting => 'Bonjour ! Je suis Yako. On joue ?';

  @override
  String get letterSoundsTitle => 'Les sons des lettres';

  @override
  String letterSoundsInstruction(String sound) {
    return 'Trouve la lettre qui fait $sound.';
  }

  @override
  String tryAgainHint(String sound) {
    return 'Écoute encore : $sound.';
  }

  @override
  String get praiseGreat => 'Bravo !';

  @override
  String get praiseWellDone => 'Super !';

  @override
  String get praiseYouFoundIt => 'Tu l\'as trouvée !';

  @override
  String letterSaysWord(String letter, String word) {
    return '$letter comme dans $word';
  }

  @override
  String get celebration => 'Hourra ! Tu as réussi !';

  @override
  String get homeButton => 'Accueil';

  @override
  String get repeatButton => 'Répète';

  @override
  String get playAgainButton => 'Rejouer';

  @override
  String get parentGateHint => 'Pour les grands : appuie 3 secondes';

  @override
  String get parentAreaTitle => 'Espace parents';

  @override
  String get languageSetting => 'Langue';

  @override
  String get draftContentNote =>
      'Les sons des lettres utilisent une voix de synthèse en attendant la voix enregistrée.';
}
