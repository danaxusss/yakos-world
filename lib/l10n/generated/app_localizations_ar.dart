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

  @override
  String get welcomeTitle => 'مرحبًا بك في عالم ياكو';

  @override
  String get welcomeBody => 'اختر اللغة، ثم أضف الطفل الذي سيلعب.';

  @override
  String get addChild => 'أضف طفلًا';

  @override
  String get editChild => 'تعديل بيانات الطفل';

  @override
  String get childName => 'الاسم الأول أو اسم الدلع';

  @override
  String get ageBandSetting => 'العمر';

  @override
  String get ageBandLittleExplorers => '2–3 سنوات: المستكشفون الصغار';

  @override
  String get ageBandCuriousMinds => '3–4 سنوات: العقول الفضولية';

  @override
  String get ageBandYoungLearners => '4–6 سنوات: المتعلّمون الصغار';

  @override
  String get ageBandBrightStars => '6–8 سنوات: النجوم اللامعة';

  @override
  String get avatarSetting => 'الصورة';

  @override
  String get saveButton => 'حفظ';

  @override
  String get deleteButton => 'حذف';

  @override
  String get cancelButton => 'إلغاء';

  @override
  String deleteChildTitle(String name) {
    return 'حذف $name؟';
  }

  @override
  String get deleteChildBody => 'سيُحذف تقدّم الطفل على هذا الجهاز.';

  @override
  String get childrenSetting => 'الأطفال';

  @override
  String get maxChildrenNote => 'يمكنك إضافة 6 أطفال على الأكثر.';

  @override
  String get whoIsPlaying => 'من سيلعب؟';

  @override
  String get toddlerModeNote =>
      'يلعب أطفال 2–3 سنوات في وضع الصغار: كل لمسة لمسة جيدة.';

  @override
  String get islandLetters => 'حديقة الحروف';

  @override
  String get islandNumbers => 'شاطئ الأرقام';

  @override
  String get islandLogic => 'غابة الألغاز';

  @override
  String get islandRobots => 'ورشة الروبوت';

  @override
  String get islandZoo => 'حديقة الاكتشاف';

  @override
  String get islandMusic => 'استوديو الموسيقى';

  @override
  String get islandArt => 'ركن الرسم';

  @override
  String get islandValues => 'بيت القيم';

  @override
  String get islandNoor => 'حديقة النور';

  @override
  String get islandComingSoon => 'هذه الجزيرة ما زالت تكبر. عُد قريبًا!';

  @override
  String get musicPadTitle => 'لنعزف الموسيقى';

  @override
  String get musicPadInstruction => 'المس الألوان والطبل لتعزف الموسيقى!';

  @override
  String musicBarLabel(int number) {
    return 'العمود $number';
  }

  @override
  String get musicDrum => 'طبل';

  @override
  String get musicBell => 'جرس';

  @override
  String get musicShaker => 'خشخيشة';

  @override
  String get echoTitle => 'قلِّد اللحن';

  @override
  String get echoInstruction => 'استمع إلى ياكو، ثم اعزف النغمات نفسها.';

  @override
  String get echoYourTurn => 'دورك الآن!';

  @override
  String get echoListenAgain => 'استمع مرة أخرى.';

  @override
  String get memoryTitle => 'لعبة الذاكرة';

  @override
  String get memoryInstruction => 'ابحث عن بطاقتين متشابهتين.';

  @override
  String get countingTitle => 'عُدَّ الأسماك';

  @override
  String get countingInstruction => 'كم سمكة؟';

  @override
  String fishCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سمكة!',
      many: '$count سمكة!',
      few: '$count سمكات!',
      two: 'سمكتان!',
      one: 'سمكة واحدة!',
    );
    return '$_temp0';
  }

  @override
  String get parentChallengeTitle => 'للكبار';

  @override
  String parentChallengeQuestion(String a, String b) {
    return 'كم يساوي $a زائد $b؟';
  }

  @override
  String numberWord(String n) {
    String _temp0 = intl.Intl.selectLogic(n, {
      '2': 'اثنان',
      '3': 'ثلاثة',
      '4': 'أربعة',
      '5': 'خمسة',
      '6': 'ستة',
      '7': 'سبعة',
      '8': 'ثمانية',
      '9': 'تسعة',
      'other': '$n',
    });
    return '$_temp0';
  }

  @override
  String get playSettings => 'إعدادات اللعب';

  @override
  String get dailyLimitSetting => 'وقت اللعب اليومي';

  @override
  String get dailyLimitNote => 'عندما ينتهي الوقت، يودّع ياكو ويذهب للنوم.';

  @override
  String get limitByAge => 'حسب العمر (20 أو 30 دقيقة)';

  @override
  String get noLimit => 'بدون حدّ';

  @override
  String minutes(int count) {
    return '$count دقيقة';
  }

  @override
  String get noorGardenSetting => 'حديقة النور';

  @override
  String get noorGardenNote => 'قصص إسلامية وأدعية وسور قصيرة.';

  @override
  String get soundSetting => 'الصوت والمؤثرات';

  @override
  String get highContrastSetting => 'تباين عالٍ';

  @override
  String get sleepGoodbye => 'ياكو نعسان. حان وقت اللعب في الخارج! أراك غدًا.';

  @override
  String get moreTimeHint =>
      'للكبار: اضغط مطوّلًا 3 ثوانٍ لإعطاء 10 دقائق إضافية';

  @override
  String get progressTitle => 'التقدّم';

  @override
  String get progressNote => 'وقت اللعب والمهارات لكل طفل';

  @override
  String get noChildrenYet => 'لا يوجد أطفال بعد.';

  @override
  String get progressPrivacyNote => 'هذا التقدّم محفوظ على هذا الجهاز فقط.';

  @override
  String playTimeSummary(int today, int week) {
    return 'اليوم: $today دقيقة · هذا الأسبوع: $week دقيقة';
  }

  @override
  String skillsMastered(int count) {
    return 'أتقنها ($count)';
  }

  @override
  String skillsPractising(int count) {
    return 'قيد التعلّم ($count)';
  }

  @override
  String skillKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'letter_sound': 'صوت الحرف',
      'count': 'العدّ',
      'other': 'مهارة',
    });
    return '$_temp0';
  }

  @override
  String get letterMatchTitle => 'أشكال الحروف';

  @override
  String get letterMatchInstruction => 'اسحب كل حرف إلى شكله في أول الكلمة.';

  @override
  String get letterMatchTapInstruction => 'المس حرفًا ليذهب إلى بيته.';

  @override
  String get noorSurahsTitle => 'سور قصيرة';

  @override
  String get noorSurahsInstruction => 'اختر سورة. استمع، ثم ردّد بعد القارئ.';

  @override
  String get noorSurahDone => 'ما شاء الله! استمعت إلى السورة كلها.';

  @override
  String get noorRecitationPending =>
      'التلاوة المسجلة برواية ورش قادمة قريبًا. إلى ذلك الحين، اقرأ مع طفلك.';

  @override
  String get backButton => 'رجوع';

  @override
  String get playButton => 'تشغيل';

  @override
  String get pauseButton => 'إيقاف مؤقت';
}
