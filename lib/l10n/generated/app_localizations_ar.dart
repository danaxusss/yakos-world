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
  String get praiseYouFoundIt => 'وَجَدْتَهُ!';

  @override
  String letterSaysWord(String letter, String word) {
    return '$letter كما في $word';
  }

  @override
  String get trafficJamTitle => 'زَحْمَةُ السَّيّاراتِ';

  @override
  String get trafficJamInstruction =>
      'حَرِّكِ السَّيّاراتِ وَالشّاحِناتِ لِتَخْرُجَ السَّيّارَةُ الْحَمْراءُ!';

  @override
  String get trafficJamPickLevel => 'اِخْتَرْ لُغْزًا!';

  @override
  String get trafficJamLocked => 'حُلَّ اللُّغْزَ الَّذي قَبْلَهُ أَوَّلًا.';

  @override
  String get trafficJamSolved =>
      'خَرَجَتِ السَّيّارَةُ الْحَمْراءُ! أَحْسَنْتَ!';

  @override
  String trafficJamLevel(int number) {
    return 'اللُّغْزُ $number';
  }

  @override
  String get trafficJamUndo => 'تَراجُعٌ';

  @override
  String get trafficJamRestart => 'مِنْ جَديدٍ';

  @override
  String get trafficJamHint => 'أَرِني حَرَكَةً';

  @override
  String get trafficJamLevels => 'كُلُّ الْأَلْغازِ';

  @override
  String get trafficJamNext => 'اللُّغْزُ التّالي';

  @override
  String get fourInARowTitle => 'أَرْبَعَةٌ في صَفٍّ';

  @override
  String get fourInARowInstruction =>
      'أَنْتَ النَّجْمَةُ، وَياكو الْقَمَرُ. اُنْقُرْ عَلى عَمودٍ لِتُسْقِطَ قُرْصًا. اِصْنَعْ أَرْبَعَةً في صَفٍّ!';

  @override
  String get fourInARowYouWin => 'أَرْبَعُ نُجومٍ في صَفٍّ! فُزْتَ!';

  @override
  String get fourInARowGoodGame =>
      'لَعِبٌ رائِعٌ! هَيّا نَلْعَبْ مَرَّةً أُخْرى!';

  @override
  String fourInARowColumn(int number) {
    return 'الْعَمودُ $number';
  }

  @override
  String get spotDiffTitle => 'اِبْحَثْ عَنِ الْفَرْقِ';

  @override
  String get spotDiffInstruction =>
      'الصّورَتانِ مُتَشابِهَتانِ تَقْريبًا. اُنْقُرْ عَلى ما هُوَ مُخْتَلِفٌ!';

  @override
  String get spotDiffFound => 'أَحْسَنْتَ، وَجَدْتَهُ!';

  @override
  String get spotDiffAllFound => 'وَجَدْتَ كُلَّ الْفُروقِ!';

  @override
  String get spotDiffFirstGrid => 'الصّورَةُ الْأولى';

  @override
  String get spotDiffSecondGrid => 'الصّورَةُ الثّانِيَةُ';

  @override
  String get spotDiffCell => 'اُنْظُرْ هُنا';

  @override
  String get codeTitle => 'رَمْزُ الْأَلْوانِ';

  @override
  String get codeInstruction =>
      'خَبَّأَ ياكو رَمْزًا سِرِّيًّا مِنَ الْأَلْوانِ. اِخْتَرْ لَوْنًا لِكُلِّ مَكانٍ، ثُمَّ اُنْقُرْ عَلى عَلامَةِ الصَّحِّ. النَّجْمَةُ تَعْني: لَوْنٌ صَحيحٌ في مَكانِهِ. الدّائِرَةُ تَعْني: لَوْنٌ صَحيحٌ في مَكانٍ آخَرَ.';

  @override
  String get codeKeepGoing =>
      'اُنْظُرْ إِلى النُّجومِ وَالدَّوائِرِ، وَحاوِلْ مَرَّةً أُخْرى!';

  @override
  String get codeHint => 'إِلَيْكَ مُساعَدَةً! لَوْنٌ واحِدٌ صارَ في مَكانِهِ.';

  @override
  String get codeSolved => 'حَلَلْتَ الرَّمْزَ!';

  @override
  String get codeCheck => 'تَحَقَّقْ مِنْ رَمْزي';

  @override
  String get codeEmptySlot => 'مَكانٌ فارِغٌ';

  @override
  String get codeStar => 'لَوْنٌ صَحيحٌ في مَكانِهِ';

  @override
  String get codeCircle => 'لَوْنٌ صَحيحٌ في مَكانٍ آخَرَ';

  @override
  String get connectDotsTitle => 'صِلِ النِّقاط';

  @override
  String get connectDotsInstruction =>
      'اُنْقُرْ عَلى النِّقاطِ بِالتَّرْتيب: واحِد، اِثْنان، ثَلاثَة… ماذا سَتَرْسُم؟';

  @override
  String connectDotsDot(String number) {
    return 'النُّقْطَة $number';
  }

  @override
  String get towerTitle => 'اِبْنِ البُرْج';

  @override
  String get towerCopyInstruction =>
      'حَرِّكِ الأَقْراصَ حَتّى تُصْبِحَ الأَعْمِدَةُ مِثْلَ الصّورَةِ الصَّغيرَة.';

  @override
  String get towerMoveInstruction =>
      'اُنْقُلِ البُرْجَ كُلَّهُ إِلى العَمودِ الَّذي عَلَيْهِ النَّجْمَة. قُرْصٌ واحِدٌ في كُلِّ مَرَّة، وَلا تَضَعْ قُرْصًا كَبيرًا فَوْقَ قُرْصٍ صَغير.';

  @override
  String get towerTooBig => 'أوه! القُرْصُ الكَبيرُ لا يوضَعُ فَوْقَ الصَّغير.';

  @override
  String get towerBuilt => 'أَحْسَنْت! مِثْلَ الصّورَةِ تَمامًا!';

  @override
  String towerPeg(String number) {
    return 'العَمود $number';
  }

  @override
  String get towerGoal => 'البُرْجُ المَطْلوب';

  @override
  String get noorNamesTitle => 'أسماء الله الحسنى';

  @override
  String get noorNamesInstruction =>
      'اضغط على كل هدية لتكتشف اسما من أسماء الله الحسنى!';

  @override
  String get noorNamesDone => 'أحسنت! اكتشفت كل الأسماء.';

  @override
  String get buildWordTitle => 'رَكِّبِ الْكَلِمَة';

  @override
  String get buildWordInstruction =>
      'رَكِّبِ الْحُرُوفَ لِتَصْنَعَ الْكَلِمَة:';

  @override
  String get buildWordDrop => 'ضَعِ الْحَرْفَ هُنا';

  @override
  String get tifinaghTitle => 'حروف تيفيناغ';

  @override
  String get tifinaghInstruction =>
      'اسحب كل حرف من حروف تيفيناغ إلى الحرف الذي يُنطق مثله.';

  @override
  String get rhymesTitle => 'أناشيد';

  @override
  String get rhymesPick => 'اخْتَرْ أُنْشُودَةً وَلْنَقْرَأْهَا مَعًا!';

  @override
  String get rhymesTapLine =>
      'أَحْسَنْتَ! اُنْقُرْ عَلَى سَطْرٍ لِتَسْمَعَهُ مَرَّةً أُخْرَى.';

  @override
  String get booksTitle => 'كُتُبٌ مُصَوَّرَةٌ';

  @override
  String get booksPick => 'اِخْتَرْ كِتَابًا!';

  @override
  String bookWrittenBy(String names) {
    return 'تَأْلِيفُ: $names';
  }

  @override
  String bookIllustratedBy(String names) {
    return 'رُسُومُ: $names';
  }

  @override
  String bookTranslatedBy(String names) {
    return 'تَرْجَمَةُ: $names';
  }

  @override
  String bookLicence(String publisher, String licence) {
    return '$publisher. الرُّخْصَةُ: $licence';
  }

  @override
  String get letterMatchMedialInstruction =>
      'اسحب كل حرف إلى شكله في وسط الكلمة.';

  @override
  String get letterMatchFinalInstruction =>
      'اسحب كل حرف إلى شكله في آخر الكلمة.';

  @override
  String get noorPillarsTitle => 'أركان الإسلام الخمسة';

  @override
  String get noorPillarsInstruction =>
      'استمع إلى ياكو واضغط على ركن الإسلام المناسب.';

  @override
  String get noorRamadanTitle => 'رمضان والعيد';

  @override
  String get noorRamadanInstruction =>
      'جاء رمضان! استمع إلى ياكو واضغط على الصورة المناسبة.';

  @override
  String get noorCreationTitle => 'من خلق الله';

  @override
  String get noorCreationInstruction => 'اضغط على كل هدية لتكتشف ما خلق الله!';

  @override
  String get noorCreationDone => 'وجدتها كلها! الحمد لله على هذه النعم!';

  @override
  String noorFoundCount(int found, int total) {
    return 'اكتشفت $found من $total';
  }

  @override
  String get valuesFeelingsTitle => 'بِماذا يَشْعُرُ ياكو؟';

  @override
  String get valuesFeelingsQuestion => 'انْظُرْ إلى ياكو. بِماذا يَشْعُر؟';

  @override
  String get valuesFeelingsPraise =>
      'أَحْسَنْت! عَرَفْتَ بِماذا يَشْعُرُ ياكو.';

  @override
  String get valuesMannersTitle => 'الكَلِماتُ السِّحْرِيَّة';

  @override
  String get valuesMannersQuestion => 'ماذا تَقول؟';

  @override
  String get valuesMannersPraise => 'أَحْسَنْت! ما أَجْمَلَ أَدَبَك!';

  @override
  String get valuesLookAgain => 'همم، لِنَنْظُرْ مَرَّةً أُخْرى.';

  @override
  String get valuesHelpingTitle => 'أَيادٍ تُساعِد';

  @override
  String get valuesHelpingToysInstruction =>
      'هَيّا نُرَتِّبُ الأَلْعاب! ماذا نَفْعَلُ أَوَّلًا؟';

  @override
  String get valuesHelpingTableInstruction =>
      'هَيّا نُجَهِّزُ المائِدَةَ لِلْعائِلَة! ماذا نَفْعَلُ أَوَّلًا؟';

  @override
  String get valuesHelpingPlantInstruction =>
      'هَيّا نَسْقي النَّبْتَة! ماذا نَفْعَلُ أَوَّلًا؟';

  @override
  String get valuesHelpingShareInstruction =>
      'هَيّا نَتَقاسَمُ وَجْبَةً خَفيفَةً مَعَ صَديق! ماذا نَفْعَلُ أَوَّلًا؟';

  @override
  String get babyAnimalsTitle => 'صِغارُ الحَيَوانات';

  @override
  String babyAnimalsMother(String baby) {
    return '$baby يَبْحَثُ عَنْ أُمِّهِ. أَيْنَ هِيَ؟';
  }

  @override
  String babyAnimalsHome(String animal) {
    return 'أَيْنَ بَيْتُ $animal؟';
  }

  @override
  String get sortItTitle => 'رَتِّبِ الأَشْياء';

  @override
  String get sortItByColor =>
      'ضَعْ كُلَّ شَيْءٍ في السَّلَّةِ الَّتي لَها نَفْسُ اللَّوْن!';

  @override
  String get sortItByShape =>
      'ضَعْ كُلَّ شَيْءٍ في السَّلَّةِ الَّتي لَها نَفْسُ الشَّكْل!';

  @override
  String sortItBasket(String name) {
    return 'السَّلَّة: $name';
  }

  @override
  String get colouringTitle => 'لِنُلَوِّن';

  @override
  String get colouringInstruction =>
      'اخْتَرْ لَوْنًا، ثُمَّ انْقُرْ عَلى الصّورَةِ لِتُلَوِّنَها!';

  @override
  String get colouringPick => 'اخْتَرْ صورَةً!';

  @override
  String get colouringNext => 'الصّورَةُ التّالِيَة';

  @override
  String colouringPictureNumber(int number) {
    return 'الصّورَةُ $number';
  }

  @override
  String get colouringPicture => 'صورَةٌ لِلتَّلْوين';

  @override
  String get subtractTitle => 'اِطْرَحِ الأَصْداف';

  @override
  String get subtractInstruction =>
      'تَدَحْرَجَتْ بَعْضُ الأَصْدافِ بَعيدًا. كَمْ صَدَفَةً بَقِيَتْ؟';

  @override
  String differenceAnswer(int total, int taken, int left) {
    return '$total ناقِص $taken يُساوي $left!';
  }

  @override
  String get clockTitle => 'كَمِ السّاعَة؟';

  @override
  String get clockInstruction => 'اُنْظُرْ إلى السّاعَة. كَمِ السّاعَةُ الآن؟';

  @override
  String clockOClock(String hour) {
    String _temp0 = intl.Intl.selectLogic(hour, {
      '1': 'السّاعَةُ الواحِدَةُ تَمامًا!',
      '2': 'السّاعَةُ الثّانِيَةُ تَمامًا!',
      '3': 'السّاعَةُ الثّالِثَةُ تَمامًا!',
      '4': 'السّاعَةُ الرّابِعَةُ تَمامًا!',
      '5': 'السّاعَةُ الخامِسَةُ تَمامًا!',
      '6': 'السّاعَةُ السّادِسَةُ تَمامًا!',
      '7': 'السّاعَةُ السّابِعَةُ تَمامًا!',
      '8': 'السّاعَةُ الثّامِنَةُ تَمامًا!',
      '9': 'السّاعَةُ التّاسِعَةُ تَمامًا!',
      '10': 'السّاعَةُ العاشِرَةُ تَمامًا!',
      '11': 'السّاعَةُ الحادِيَةَ عَشْرَةَ تَمامًا!',
      '12': 'السّاعَةُ الثّانِيَةَ عَشْرَةَ تَمامًا!',
      'other': 'السّاعَةُ $hour تَمامًا!',
    });
    return '$_temp0';
  }

  @override
  String clockHalfPast(String hour) {
    String _temp0 = intl.Intl.selectLogic(hour, {
      '1': 'السّاعَةُ الواحِدَةُ والنِّصْف!',
      '2': 'السّاعَةُ الثّانِيَةُ والنِّصْف!',
      '3': 'السّاعَةُ الثّالِثَةُ والنِّصْف!',
      '4': 'السّاعَةُ الرّابِعَةُ والنِّصْف!',
      '5': 'السّاعَةُ الخامِسَةُ والنِّصْف!',
      '6': 'السّاعَةُ السّادِسَةُ والنِّصْف!',
      '7': 'السّاعَةُ السّابِعَةُ والنِّصْف!',
      '8': 'السّاعَةُ الثّامِنَةُ والنِّصْف!',
      '9': 'السّاعَةُ التّاسِعَةُ والنِّصْف!',
      '10': 'السّاعَةُ العاشِرَةُ والنِّصْف!',
      '11': 'السّاعَةُ الحادِيَةَ عَشْرَةَ والنِّصْف!',
      '12': 'السّاعَةُ الثّانِيَةَ عَشْرَةَ والنِّصْف!',
      'other': 'السّاعَةُ $hour والنِّصْف!',
    });
    return '$_temp0';
  }

  @override
  String get dirhamTitle => 'دُكّانُ الدَّراهِم';

  @override
  String get dirhamInstruction => 'كَمْ دِرْهَمًا هُنا؟';

  @override
  String dirhamCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دِرْهَم!',
      many: '$count دِرْهَمًا!',
      few: '$count دَراهِم!',
      two: 'دِرْهَمان!',
      one: 'دِرْهَمٌ واحِد!',
    );
    return '$_temp0';
  }

  @override
  String get dirhamSymbol => 'درهم';

  @override
  String get stickerBookTitle => 'ملصقاتي';

  @override
  String get stickerBookIntro => 'هذه ملصقاتك! أكمل لعبة لتربح ملصقًا جديدًا.';

  @override
  String get friendKiki => 'كيكي';

  @override
  String get friendKikiHello =>
      'مرحبًا! أنا كيكي الببغاء. أردّد كل صوت. هيّا نلعب بالحروف!';

  @override
  String get friendJamal => 'جمال';

  @override
  String get friendJamalHello =>
      'السلام عليكم! أنا جمال الجمل. هيّا نعدّ معًا!';

  @override
  String get friendQonfod => 'قنفود';

  @override
  String get friendQonfodHello => 'مرحبًا! أنا قنفود القنفذ. أحبّ الألغاز!';

  @override
  String get friendBip => 'بيب';

  @override
  String get friendBipHello => 'بيب بيب! أنا بيب. قل لي إلى أين أذهب!';

  @override
  String get friendBellarej => 'بلّارج';

  @override
  String get friendBellarejHello =>
      'مرحبًا! أنا بلّارج اللقلق. تعال نتعرّف على الحيوانات!';

  @override
  String get friendMimi => 'ميمي';

  @override
  String get friendMimiHello => 'مياو! أنا ميمي. هيّا نصنع الموسيقى!';

  @override
  String get friendTala => 'تالا';

  @override
  String get friendTalaHello => 'مرحبًا! أنا تالا الحرباء. المسني فأغيّر لوني!';

  @override
  String get friendSalma => 'سلمى';

  @override
  String get friendSalmaHello =>
      'السلام عليكم! أنا سلمى الحمامة. هيّا نكون لطفاء معًا.';

  @override
  String get dotsGameTitle => 'لُعْبَةُ النِّقاط';

  @override
  String dotsGameInstruction(String letter) {
    return 'ضَعِ النِّقاطَ لِتَصْنَعَ حَرْفَ $letter';
  }

  @override
  String dotsGameMadeOther(String letter) {
    return 'هَذا حَرْفُ $letter';
  }

  @override
  String dotsGameChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نِقاط',
      two: 'نُقْطَتان',
      one: 'نُقْطَةٌ واحِدَة',
    );
    return '$_temp0';
  }

  @override
  String get dotsGameAbove => 'فَوْقَ الحَرْف';

  @override
  String get dotsGameBelow => 'تَحْتَ الحَرْف';

  @override
  String get harakatTitle => 'الحركات';

  @override
  String harakatInstruction(String sound) {
    return 'أين $sound؟';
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
  String get drawingTitle => 'لنرسم';

  @override
  String get drawingInstruction => 'اختر لونًا وارسم بإصبعك!';

  @override
  String get drawingPaper => 'ورقة الرسم';

  @override
  String get drawingUndo => 'تراجع';

  @override
  String get drawingClear => 'نظّف الورقة';

  @override
  String get drawingThin => 'فرشاة رفيعة';

  @override
  String get drawingThick => 'فرشاة عريضة';

  @override
  String get drawingEraser => 'ممحاة';

  @override
  String get zooTitle => 'أصوات الحيوانات';

  @override
  String zooInstruction(String sound) {
    return 'مَن يقول $sound؟';
  }

  @override
  String get colorsTitle => 'ابحث عن اللون';

  @override
  String whereIs(String thing) {
    return 'أين $thing؟';
  }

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
  String get allGamesSetting => 'ألعاب كل الأعمار';

  @override
  String get allGamesNote => 'اعرض كل الألعاب، لا فقط ألعاب عمر طفلك.';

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
  String get spellItTitle => 'تَهَجَّ الكَلِمَة';

  @override
  String get spellItInstruction => 'رَتِّبِ الحُروفَ لِتَكْتُبَ الكَلِمَة.';

  @override
  String get letterMatchTitle => 'أشكال الحروف';

  @override
  String get letterMatchInstruction => 'اسحب كل حرف إلى شكله في أول الكلمة.';

  @override
  String get letterMatchTapInstruction => 'المس حرفًا ليذهب إلى بيته.';

  @override
  String get addingTitle => 'اِجْمَعِ الأَصْدَاف';

  @override
  String get addingInstruction => 'كَمْ صَدَفَةً في المَجْمُوع؟';

  @override
  String sumAnswer(int a, int b, int total) {
    return '$a زائِد $b يُساوي $total!';
  }

  @override
  String get findNumberTitle => 'اِبْحَثْ عَنِ العَدَد';

  @override
  String findNumberInstruction(int number) {
    return 'أَيْنَ العَدَد $number؟';
  }

  @override
  String get nextNumberTitle => 'ما العَدَدُ التّالي؟';

  @override
  String get nextNumberInstruction => 'ما العَدَدُ الَّذي يَأْتي بَعْدَ ذلِك؟';

  @override
  String get patternsTitle => 'الأَنْماط';

  @override
  String get patternsInstruction => 'ما الَّذي يَأْتي بَعْدَ ذلِك؟';

  @override
  String get oddOneOutTitle => 'المُخْتَلِف';

  @override
  String get oddOneOutInstruction => 'أَيُّها مُخْتَلِف؟';

  @override
  String get bigAndSmallTitle => 'كَبير وَصَغير';

  @override
  String get sizeBiggestInstruction => 'اُنْقُرْ عَلى الأَكْبَر.';

  @override
  String get sizeSmallestInstruction => 'اُنْقُرْ عَلى الأَصْغَر.';

  @override
  String get colorRed => 'أَحْمَر';

  @override
  String get colorBlue => 'أَزْرَق';

  @override
  String get colorYellow => 'أَصْفَر';

  @override
  String get colorGreen => 'أَخْضَر';

  @override
  String get moreOrFewerTitle => 'أَكْثَر أَمْ أَقَلّ';

  @override
  String get compareMoreInstruction => 'أَيْنَ نُجومُ البَحْرِ أَكْثَر؟';

  @override
  String get compareFewerInstruction => 'أَيْنَ نُجومُ البَحْرِ أَقَلّ؟';

  @override
  String get tracingNumbersTitle => 'ارسم الأرقام';

  @override
  String get tracingInstruction => 'اتبع النقاط بإصبعك.';

  @override
  String get robotDriveTitle => 'حرِّك بيب';

  @override
  String get robotDriveInstruction =>
      'ساعد بيب ليصل إلى النجمة. اضغط على سهم ليتحرك.';

  @override
  String get robotPlanTitle => 'خطِّط طريق بيب';

  @override
  String get robotPlanInstruction => 'رتِّب الأسهم، ثم اضغط على تشغيل.';

  @override
  String get robotFixTitle => 'أصلح طريق بيب';

  @override
  String get robotFixInstruction =>
      'هناك سهم خاطئ. اضغط عليه لتغييره، ثم اضغط على تشغيل.';

  @override
  String get robotPlayButton => 'تشغيل';

  @override
  String get robotTryAgain => 'اقتربت! لنحاول مرة أخرى.';

  @override
  String get robotUp => 'أعلى';

  @override
  String get robotDown => 'أسفل';

  @override
  String get robotLeft => 'يسار';

  @override
  String get robotRight => 'يمين';

  @override
  String get tracingLettersTitle => 'اكتب الحروف';

  @override
  String get blendingTitle => 'ادمج الأصوات';

  @override
  String blendingInstruction(String sound) {
    return 'اسمع: $sound. ما هي الكلمة؟';
  }

  @override
  String get rhymePairsTitle => 'كَلِمَات مُتَشَابِهَة';

  @override
  String get rhymePairsInstruction =>
      'اِلْمِسْ صُورَتَيْنِ لَهُمَا نَفْسُ النِّهَايَة.';

  @override
  String get rhymePairsMatch => 'لَهُمَا نَفْسُ النِّهَايَة!';

  @override
  String get rhymePairsNoMatch =>
      'هَاتَانِ لَا تَتَشَابَهَان. اِسْمَعْ مَرَّةً أُخْرَى.';

  @override
  String get sightWordsTitle => 'كلمات أتعرف عليها';

  @override
  String sightWordsInstruction(String sound) {
    return 'أين الكلمة $sound؟';
  }

  @override
  String get syllablesTitle => 'المقاطع';

  @override
  String syllablesInstruction(String sound) {
    return 'أين المقطع $sound؟';
  }

  @override
  String get soundEffectsSetting => 'المؤثرات الصوتية';

  @override
  String get musicSetting => 'موسيقى الخلفية';

  @override
  String get shapeHuntTitle => 'صَيْدُ الأَشْكال';

  @override
  String get findCircleInstruction => 'أَيْنَ الدّائِرَة؟';

  @override
  String get findSquareInstruction => 'أَيْنَ المُرَبَّع؟';

  @override
  String get findTriangleInstruction => 'أَيْنَ المُثَلَّث؟';

  @override
  String get findStarInstruction => 'أَيْنَ النَّجْمَة؟';

  @override
  String get findHeartInstruction => 'أَيْنَ القَلْب؟';

  @override
  String get shapeCircle => 'دائِرَة';

  @override
  String get shapeSquare => 'مُرَبَّع';

  @override
  String get shapeTriangle => 'مُثَلَّث';

  @override
  String get shapeStar => 'نَجْمَة';

  @override
  String get shapeHeart => 'قَلْب';

  @override
  String get noorSurahsTitle => 'سور قصيرة';

  @override
  String get noorSurahsInstruction => 'اختر سورة. استمع، ثم ردّد بعد القارئ.';

  @override
  String get noorSurahDone => 'ما شاء الله! استمعت إلى السورة كلها.';

  @override
  String get noorRepeatOn => 'ردّد بعد القارئ: مفعّل';

  @override
  String get noorRepeatOff => 'ردّد بعد القارئ: متوقف';

  @override
  String get noorRecitationPending =>
      'التلاوة المسجلة برواية ورش قادمة قريبًا. إلى ذلك الحين، اقرأ مع طفلك.';

  @override
  String get backButton => 'رجوع';

  @override
  String get playButton => 'تشغيل';

  @override
  String get pauseButton => 'إيقاف مؤقت';

  @override
  String get noorWuduTitle => 'خطوات الوضوء';

  @override
  String get noorWuduInstruction => 'هيا نتوضأ! اضغط على الخطوة التالية.';

  @override
  String get noorSalahTitle => 'حركات الصلاة';

  @override
  String get noorSalahInstruction => 'هيا نصلي ركعة! اضغط على الحركة التالية.';

  @override
  String get sequenceWhatNext => 'هممم، ماذا يأتي بعد ذلك؟';

  @override
  String get noorDuaTitle => 'أدعية يومية';

  @override
  String get noorDuaInstruction =>
      'استمع إلى دعاء ياكو. متى نقوله؟ اضغط على الصورة.';

  @override
  String get nextButton => 'التالي';

  @override
  String get noorKindTitle => 'اختيارات طيبة';

  @override
  String get kindPraise => 'هذا لطيف! ما شاء الله!';

  @override
  String get kindThinkAgain => 'هممم، بماذا سيشعر؟ انظر مرة أخرى.';

  @override
  String get animCousinFati => 'فَاطِي';

  @override
  String get animCousinJasmine => 'يَاسْمِين';

  @override
  String get animCousinJawhar => 'جَوْهَر';

  @override
  String get animCousinLyna => 'لِينَا';

  @override
  String get storyIslandName => 'شَجَرَةُ الحِكاياتِ';

  @override
  String get storyFatiAppleTitle => 'تُفّاحَةُ فاطي';

  @override
  String get storyJawharBallTitle => 'كُرَةُ جَوْهَر';

  @override
  String get storyJasmineTidyTitle => 'ياسمين تُرَتِّبُ';

  @override
  String get storyRamadanTitle => 'لَيْلَةُ الفَوانيسِ';

  @override
  String get storyKindPraise => 'ما أَلْطَفَ هٰذا!';

  @override
  String get storyThinkAgain => 'هُمْمْ. أَيُّهُما أَلْطَفُ؟';

  @override
  String get storyKindShown => 'لِنَكُنْ لُطَفاءَ، هٰكَذا!';

  @override
  String get storyGoodChoice => 'اِخْتِيارٌ جَميلٌ!';

  @override
  String get storyTheEnd => 'النِّهايَةُ! يا لَها مِنْ قِصَّةٍ جَميلَةٍ.';

  @override
  String get storyOptionShare => 'المُشارَكَةُ';

  @override
  String get storyOptionKeep => 'الاِحْتِفاظُ بِالكُلِّ';

  @override
  String get storyOptionWalkAway => 'الذَّهابُ بَعيدًا';

  @override
  String get storyOptionGiveTurn => 'إِعْطاءُ دَوْرٍ';

  @override
  String get storyOptionKeepPlaying => 'مُواصَلَةُ اللَّعِبِ';

  @override
  String get storyOptionTidy => 'التَّرْتيبُ';

  @override
  String get storyOptionRedBook => 'الكِتابُ الأَحْمَرُ';

  @override
  String get storyOptionBlueBook => 'الكِتابُ الأَزْرَقُ';

  @override
  String get storyOptionGreenBook => 'الكِتابُ الأَخْضَرُ';

  @override
  String get storyNameYako => 'ياكو';

  @override
  String get storyNameFati => 'فاطي';

  @override
  String get storyNameJasmine => 'ياسمين';

  @override
  String get storyNameLyna => 'لينا';

  @override
  String get storyNameJawhar => 'جَوْهَر';

  @override
  String get storyFatiApple1 => 'مَعَ فاطي تُفّاحَةٌ حَمْراءُ كَبيرَةٌ.';

  @override
  String get storyFatiApple2 => 'ياكو جائِعٌ. بَطْنُهُ يُقَرْقِرُ!';

  @override
  String get storyFatiApple3 => 'ماذا تَفْعَلُ فاطي؟';

  @override
  String get storyFatiApple4 => 'لِنُقَطِّعْها. عُدَّ القِطَعَ!';

  @override
  String get storyFatiApple5 => 'ياكو وَفاطي يَأْكُلانِ مَعًا. لَذيذٌ!';

  @override
  String get storyFatiApple6 => 'المُشارَكَةُ تُفْرِحُ الجَميعَ!';

  @override
  String get storyJawharBall1 => 'جَوْهَرُ يُحِبُّ كُرَةَ القَدَمِ.';

  @override
  String get storyJawharBall2 => 'فاطي تُريدُ دَوْرًا أَيْضًا.';

  @override
  String get storyJawharBall3 => 'ماذا يَفْعَلُ جَوْهَرُ؟';

  @override
  String get storyJawharBall4 => 'اِرْكُلي يا فاطي! ثُمَّ دَوْرُ جَوْهَرَ.';

  @override
  String get storyJawharBall5 => 'عُدَّ الأَهْدافَ مَعَ جَوْهَرَ!';

  @override
  String get storyJawharBall6 => 'اللَّعِبُ بِالدَّوْرِ أَمْتَعُ!';

  @override
  String get storyJasmineTidy1 => 'أوه! الأَلْعابُ في كُلِّ مَكانٍ!';

  @override
  String get storyJasmineTidy2 => 'ماذا تَفْعَلُ ياسمينُ؟';

  @override
  String get storyJasmineTidy3 => 'ساعِدْ ياسمينَ في جَمْعِ الأَلْعابِ!';

  @override
  String get storyJasmineTidy4 =>
      'كُلُّ شَيْءٍ مُرَتَّبٌ! حانَ وَقْتُ القِصَّةِ.';

  @override
  String get storyJasmineTidy5 => 'أَيَّ كِتابٍ نَقْرَأُ؟';

  @override
  String get storyJasmineTidy6 =>
      'شُكْرًا يا ياسمينُ! القِراءَةُ مَعًا مُمْتِعَةٌ.';

  @override
  String get storyRamadan1 => 'اُنْظُرْ إِلى الهِلالِ. إِنَّهُ رَمَضانُ!';

  @override
  String get storyRamadan2 => 'أَضِئِ الفَوانيسَ! عُدَّها.';

  @override
  String get storyRamadan3 => 'غَرَبَتِ الشَّمْسُ. حانَ وَقْتُ الإِفْطارِ!';

  @override
  String get storyRamadan4 => 'مَعَ ياسمينَ حَلْوى. ماذا تَفْعَلُ؟';

  @override
  String get storyRamadan5 => 'جَوْهَرُ يُساعِدُ في حَمْلِ الطَّعامِ.';

  @override
  String get storyRamadan6 => 'يَدْعونَ اللهَ مَعًا. رَمَضانُ كَريمٌ!';

  @override
  String get gamesALetterBalloonsTitle => 'بالوناتُ الحُروف';

  @override
  String gamesABalloonsInstruction(String sound) {
    return 'فَرْقِعِ البالوناتِ الَّتي تَقولُ: $sound';
  }

  @override
  String get gamesAFirstSoundTitle => 'الصَّوْتُ الأَوَّل';

  @override
  String gamesAFirstSoundInstruction(String sound) {
    return 'ما الَّذي يَبْدَأُ بِـ $sound؟';
  }

  @override
  String get gamesAFeedCamelTitle => 'أَطْعِمْ جَمال';

  @override
  String gamesAFeedCamelInstruction(int count) {
    return 'جَمالٌ يُريدُ تَمْرًا! أَعْطِهِ $count.';
  }

  @override
  String get gamesAFeedCamelYum => 'لَذيذ! شُكْرًا!';

  @override
  String get gamesAFeedCamelMore => 'أُريدُ المَزيد!';

  @override
  String get gamesAFeedCamelLess => 'أوه، هذا كَثير!';

  @override
  String get gamesAGiveButton => 'أَعْطِ';

  @override
  String get gamesANumberTrainTitle => 'قِطارُ الأَرْقام';

  @override
  String get gamesANumberTrainInstruction => 'أَيُّ رَقْمٍ ناقِص؟';

  @override
  String get gamesAShadowTitle => 'اِبْحَثْ عَنِ الظِّلّ';

  @override
  String get gamesAMissingTitle => 'ماذا اخْتَفى؟';

  @override
  String get gamesAMissingLook => 'اُنْظُرْ جَيِّدًا!';

  @override
  String get sunMoonTitle => 'شَمْسِيَّة أَمْ قَمَرِيَّة؟';

  @override
  String get sunMoonInstruction =>
      'هَلْ تَسْمَعُ اللَّام؟ ضَعِ الْكَلِمَةَ مَعَ الْقَمَر. لَا تَسْمَعُهَا؟ ضَعْهَا مَعَ الشَّمْس.';

  @override
  String get sunMoonHint => 'اِسْمَعْ جَيِّدًا! هَلْ تَسْمَعُ اللَّام؟';

  @override
  String get gamesBHomesTitle => 'أَيْنَ أَعِيشُ؟';

  @override
  String get gamesBHomesInstruction => 'أَيْنَ يَعِيشُ؟';

  @override
  String get gamesBHidingTitle => 'مَنْ يَخْتَبِئُ؟';

  @override
  String get gamesBHidingInstruction => 'مَنْ يَخْتَبِئُ؟ اِسْتَمِعْ!';

  @override
  String get gamesBLoudQuietTitle => 'عَالٍ وَهَادِئٌ';

  @override
  String get gamesBLoud => 'بِصَوْتٍ عَالٍ!';

  @override
  String get gamesBQuiet => 'بِصَوْتٍ هَادِئٍ!';

  @override
  String get gamesBLoudQuietListen =>
      'اِسْتَمِعْ، ثُمَّ اِعْزِفْ عَلَى الطَّبْلِ!';

  @override
  String get gamesBStampTitle => 'اِطْبَعْ صُورَةً';

  @override
  String get gamesBStampInstruction =>
      'اِخْتَرْ خَتْمًا، ثُمَّ اُنْقُرْ عَلَى الصُّورَةِ!';

  @override
  String get gamesBStampBackground => 'غَيِّرِ الْخَلْفِيَّةَ';

  @override
  String get gamesBRobotCollectTitle => 'اِجْمَعِ النُّجُومَ';

  @override
  String get gamesBRobotCollectInstruction =>
      'اِجْمَعْ كُلَّ النُّجُومِ، ثُمَّ اضْغَطْ عَلَى تَشْغِيلٍ.';

  @override
  String get gamesBDeedsTitle => 'أَعْمَالٌ طَيِّبَةٌ';

  @override
  String get gamesBDeedsQuestion => 'مَا الْعَمَلُ الطَّيِّبُ الَّذِي تَرَاهُ؟';

  @override
  String get gamesBDeedsPraise => 'نَعَمْ! هَذَا عَمَلٌ طَيِّبٌ!';

  @override
  String get scratchTitle => 'اِمْسَحْ وَاكْتَشِفْ';

  @override
  String get scratchInstruction =>
      'اِمْسَحِ الأَلْوانَ لِتَجِدَ الحَيَوانَ المُخْتَبِئَ!';

  @override
  String get copyPatternTitle => 'اُنْسُخِ الرَّسْمَ';

  @override
  String get copyPatternInstruction =>
      'اِصْنَعْ نَفْسَ الرَّسْمِ! اِخْتَرْ لَوْنًا، ثُمَّ اُنْقُرْ عَلى مُرَبَّعٍ.';

  @override
  String get copyPatternModel => 'الرَّسْمُ الَّذي نَنْسَخُهُ';

  @override
  String get copyPatternAlmost =>
      'اِقْتَرَبْتَ! حاوِلْ مَرَّةً أُخْرى في الأَماكِنِ الفارِغَةِ.';

  @override
  String get copyTrainTitle => 'قِطارُ الذّاكِرَةِ';

  @override
  String get copyTrainLook => 'اُنْظُرْ إِلى القِطارِ! تَذَكَّرْ أَلْوانَهُ.';

  @override
  String get copyTrainInstruction => 'الآنَ اِبْنِ نَفْسَ القِطارِ!';

  @override
  String get copyTrainLookAgain => 'اُنْظُرْ مَرَّةً أُخْرى';

  @override
  String get placesTitle => 'أَيْنَ هُوَ؟';

  @override
  String get placesAskOn => 'أَيُّها فَوْقَ الصُّنْدوقِ؟';

  @override
  String get placesAskUnder => 'أَيُّها تَحْتَ الصُّنْدوقِ؟';

  @override
  String get placesAskIn => 'أَيُّها داخِلَ الصُّنْدوقِ؟';

  @override
  String get placesAskNextTo => 'أَيُّها بِجانِبِ الصُّنْدوقِ؟';

  @override
  String get placesOn => 'فَوْقَ الصُّنْدوقِ!';

  @override
  String get placesUnder => 'تَحْتَ الصُّنْدوقِ!';

  @override
  String get placesIn => 'داخِلَ الصُّنْدوقِ!';

  @override
  String get placesNextTo => 'بِجانِبِ الصُّنْدوقِ!';

  @override
  String get creditsTitle => 'شكر وتقدير';

  @override
  String get creditsNote =>
      'عالم ياكو مجاني ومفتوح المصدر. يستخدم هذه الأصوات والخطوط والنصوص المجانية. شكرًا لكل من شاركها.';

  @override
  String get tictactoeTitle => 'اِلْعَبْ مَعَ ياكو';

  @override
  String get tictactoeInstruction =>
      'أَنْتَ النَّجْمَةُ، وَياكو الْقَمَرُ. ضَعْ ثَلاثَ نُجومٍ في صَفٍّ واحِدٍ!';

  @override
  String get tictactoeYouWin => 'ثَلاثُ نُجومٍ في صَفٍّ! فُزْتَ!';

  @override
  String get tictactoeGoodGame => 'لُعْبَةٌ جَميلَةٌ! مَرَّةً أُخْرى؟';

  @override
  String get tictactoeStar => 'نَجْمَةٌ';

  @override
  String get tictactoeMoon => 'قَمَرٌ';

  @override
  String get tictactoeEmpty => 'مُرَبَّعٌ فارِغٌ';

  @override
  String get fairShareTitle => 'قِسْمَةٌ عادِلَة';

  @override
  String get fairShareInstruction =>
      'وَزِّعْ كُلَّ التَّمْر. كُلُّ صَديقٍ يَأْخُذُ نَفْسَ العَدَد!';

  @override
  String fairShareEveryoneHas(int count) {
    return 'لِكُلِّ واحِدٍ $count!';
  }

  @override
  String get fairShareFair => 'هٰذا عَدْل!';

  @override
  String get fairShareIsItFair => 'هُمْ، هَلْ هٰذا عَدْل؟';

  @override
  String get fairSharePlate => 'أَعْطِ تَمْرَة';

  @override
  String get fairShareTakeBack => 'أَرْجِعِ التَّمْرَة';

  @override
  String get balanceTitle => 'وازِنِ المِيزان';

  @override
  String balanceInstruction(int count) {
    return 'اِجْعَلِ المِيزانَ مُسْتَوِيًا! السَّلَّةُ تَزِنُ $count.';
  }

  @override
  String get balanceTooHeavy => 'ثَقيلٌ جِدًّا! أَنْزِلْ واحِدًا.';

  @override
  String balanceThatMakes(int count) {
    return 'هٰذا يُساوي $count!';
  }

  @override
  String balanceWeight(int count) {
    return 'وَزْنُ $count';
  }

  @override
  String get privacyTitle => 'سياسة الخصوصية';

  @override
  String get songBoxTitle => 'صُنْدُوقُ الْأَغَانِي';

  @override
  String get songBoxInstruction =>
      'اُنْقُرْ عَلَى صُورَةٍ لِتَسْمَعَ أُغْنِيَةً! اُنْقُرْ مَرَّةً أُخْرَى لِلتَّوَقُّفِ.';

  @override
  String get kidLockSetting => 'قفل الطفل على هذا الحاسوب';

  @override
  String get kidLockNote =>
      'ملء الشاشة. زر ويندوز وAlt+Tab ومدير المهام معطّلة. يبقى Alt+F4 يغلق التطبيق.';

  @override
  String get closeAppButton => 'إغلاق عالم ياكو';

  @override
  String get pointerSizeSetting => 'حجم مؤشر الفأرة';

  @override
  String get pointerSizeNote => 'المؤشر الأكبر أسهل على الصغار في المتابعة.';

  @override
  String get pointerNormal => 'عادي';

  @override
  String get pointerBig => 'كبير';

  @override
  String get pointerBigger => 'أكبر';

  @override
  String get pointerHuge => 'كبير جدًّا';

  @override
  String get tvTitle => 'تلفاز ياكو';

  @override
  String get tvPick => 'اِخْتَرْ فيديو لِتُشاهِدَهُ!';

  @override
  String get tvTimeUp =>
      'اِنْتَهى وَقْتُ التِّلْفازِ اليَوْمَ. هَيّا نَلْعَبُ لُعْبَةً!';

  @override
  String get tvCantPlay =>
      'أوه! هٰذا الفيديو لا يَعْمَلُ. هَيّا نَخْتارُ غَيْرَهُ.';

  @override
  String get tvPlay => 'تشغيل';

  @override
  String get tvPause => 'إيقاف مؤقت';

  @override
  String get tvBack => 'العودة إلى الفيديوهات';

  @override
  String get tvSettingsNote => 'الفيديوهات ووقت المشاهدة';

  @override
  String get tvShowSetting => 'إظهار تلفاز ياكو لطفلي';

  @override
  String get tvLimitSetting => 'وقت المشاهدة اليومي';

  @override
  String get tvLimitNote => 'لكل طفل. وهو جزء من وقت اللعب اليومي.';

  @override
  String get tvLimitByAge => 'حسب العمر (10 أو 15 دقيقة)';

  @override
  String get tvYourVideos => 'فيديوهاتك';

  @override
  String get tvIncludedVideos => 'الفيديوهات المرفقة';

  @override
  String get tvAddVideos => 'إضافة فيديوهات';

  @override
  String get tvAdding => 'جارٍ النسخ…';

  @override
  String get tvAddNote =>
      'اختر فيديوهات MP4 من هذا الجهاز. تُنسخ إلى التطبيق وتعمل بدون إنترنت ولا تغادر الجهاز أبدًا.';

  @override
  String tvAddFailed(String names) {
    return 'تعذّرت إضافة: $names. استعمل ملفات MP4 وتحقق من المساحة الفارغة.';
  }

  @override
  String get tvPickerFailed => 'تعذّر فتح نافذة الملفات.';

  @override
  String tvMegabytes(int size) {
    return '$size ميغابايت';
  }

  @override
  String get tvRename => 'إعادة تسمية الفيديو';

  @override
  String tvDeleteTitle(String title) {
    return 'حذف $title؟';
  }

  @override
  String get tvDeleteNote => 'يُحذف من تلفاز ياكو. يبقى ملفك الأصلي في مكانه.';

  @override
  String castHello(String name) {
    return 'مرحبًا! أنا $name. هيّا نلعب!';
  }

  @override
  String castFourInARow(String name) {
    return 'أَنْتَ النَّجْمَةُ، وَ$name الْقَمَرُ. اُنْقُرْ عَلى عَمودٍ لِتُسْقِطَ قُرْصًا. اِصْنَعْ أَرْبَعَةً في صَفٍّ!';
  }

  @override
  String castCode(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'خَبَّأَتْ',
      'other': 'خَبَّأَ',
    });
    return '$_temp0 $name رَمْزًا سِرِّيًّا مِنَ الْأَلْوانِ. اِخْتَرْ لَوْنًا لِكُلِّ مَكانٍ، ثُمَّ اُنْقُرْ عَلى عَلامَةِ الصَّحِّ. النَّجْمَةُ تَعْني: لَوْنٌ صَحيحٌ في مَكانِهِ. الدّائِرَةُ تَعْني: لَوْنٌ صَحيحٌ في مَكانٍ آخَرَ.';
  }

  @override
  String castPlayWith(String name) {
    return 'اِلْعَبْ مَعَ $name';
  }

  @override
  String castTicTacToe(String name) {
    return 'أَنْتَ النَّجْمَةُ، وَ$name الْقَمَرُ. ضَعْ ثَلاثَ نُجومٍ في صَفٍّ واحِدٍ!';
  }

  @override
  String castEcho(String name) {
    return 'استمع إلى $name، ثم اعزف النغمات نفسها.';
  }

  @override
  String castSleepy(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'نعسانة',
      'other': 'نعسان',
    });
    return '$name $_temp0. حان وقت اللعب في الخارج! أراك غدًا.';
  }

  @override
  String castPillars(String name) {
    return 'استمع إلى $name واضغط على ركن الإسلام المناسب.';
  }

  @override
  String castRamadan(String name) {
    return 'جاء رمضان! استمع إلى $name واضغط على الصورة المناسبة.';
  }

  @override
  String castDua(String name) {
    return 'استمع إلى دعاء $name. متى نقوله؟ اضغط على الصورة.';
  }

  @override
  String castFeelsTitle(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'تَشْعُرُ',
      'other': 'يَشْعُرُ',
    });
    return 'بِماذا $_temp0 $name؟';
  }

  @override
  String castFeels(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'تَشْعُر',
      'other': 'يَشْعُر',
    });
    return 'انْظُرْ إلى $name. بِماذا $_temp0؟';
  }

  @override
  String castAppleTitle(String name) {
    return 'تُفّاحَةُ $name';
  }

  @override
  String castHasApple(String name) {
    return 'مَعَ $name تُفّاحَةٌ حَمْراءُ كَبيرَةٌ.';
  }

  @override
  String castHungry(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': '$name جائِعَةٌ. بَطْنُها يُقَرْقِرُ!',
      'other': '$name جائِعٌ. بَطْنُهُ يُقَرْقِرُ!',
    });
    return '$_temp0';
  }

  @override
  String castWhatToDo(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'تَفْعَلُ',
      'other': 'يَفْعَلُ',
    });
    return 'ماذا $_temp0 $name؟';
  }

  @override
  String castEatTogether(String name, String other, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'تَأْكُلانِ',
      'other': 'يَأْكُلانِ',
    });
    return '$name وَ$other $_temp0 مَعًا. لَذيذٌ!';
  }

  @override
  String castBallTitle(String name) {
    return 'كُرَةُ $name';
  }

  @override
  String castLovesFootball(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'تُحِبُّ',
      'other': 'يُحِبُّ',
    });
    return '$name $_temp0 كُرَةَ القَدَمِ.';
  }

  @override
  String castWantsTurn(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'تُريدُ',
      'other': 'يُريدُ',
    });
    return '$name $_temp0 دَوْرًا أَيْضًا.';
  }

  @override
  String castKick(String name, String other, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'اِرْكُلي',
      'other': 'اِرْكُلْ',
    });
    return '$_temp0 يا $name! ثُمَّ دَوْرُ $other.';
  }

  @override
  String castCountGoals(String name) {
    return 'عُدَّ الأَهْدافَ مَعَ $name!';
  }

  @override
  String castTidyTitle(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'تُرَتِّبُ',
      'other': 'يُرَتِّبُ',
    });
    return '$name $_temp0';
  }

  @override
  String castHelpTidy(String name) {
    return 'ساعِدْ $name في جَمْعِ الأَلْعابِ!';
  }

  @override
  String castThankYou(String name) {
    return 'شُكْرًا يا $name! القِراءَةُ مَعًا مُمْتِعَةٌ.';
  }

  @override
  String castHasCookies(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': 'تَفْعَلُ',
      'other': 'يَفْعَلُ',
    });
    return 'مَعَ $name حَلْوى. ماذا $_temp0؟';
  }

  @override
  String castCarriesFood(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': '$name تُساعِدُ',
      'other': '$name يُساعِدُ',
    });
    return '$_temp0 في حَمْلِ الطَّعامِ.';
  }

  @override
  String get heroTitle => 'مَنْ تُريدُ أَنْ تَكونَ؟';

  @override
  String heroConfirm(String name) {
    return 'اِلْعَبْ مَعَ $name';
  }

  @override
  String get heroChange => 'غَيِّرْ شَخْصِيَّتي';
}
