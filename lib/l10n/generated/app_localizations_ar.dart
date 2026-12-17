// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'عالم ياكو';

  @override
  String get homeGreeting => 'مرحبًا! أنا ياكو. هيّا نلعب!';

  @override
  String get letterSoundsTitle => 'أصوات الحروف';

  @override
  String letterSoundsInstruction(String sound) {
    return 'أين الحرف الذي يقول $sound؟';
  }

  @override
  String tryAgainHint(String sound) {
    return 'اسمع مرة أخرى: $sound.';
  }

  @override
  String get praiseGreat => 'أحسنت!';

  @override
  String get praiseWellDone => 'رائع!';

  @override
  String get praiseYouFoundIt => 'وجدته!';

  @override
  String letterSaysWord(String letter, String word) {
    return '$letter كما في $word';
  }

  @override
  String get celebration => 'مرحى! لقد نجحت!';

  @override
  String get homeButton => 'الرئيسية';

  @override
  String get repeatButton => 'أعد القول';

  @override
  String get playAgainButton => 'العب مرة أخرى';

  @override
  String get parentGateHint => 'للكبار: اضغط مطولًا لمدة 3 ثوانٍ';

  @override
  String get parentAreaTitle => 'ركن الوالدين';

  @override
  String get languageSetting => 'اللغة';

  @override
  String get draftContentNote =>
      'تُنطق الحروف بصوت الحاسوب إلى أن يجهز الصوت المسجّل.';
}
