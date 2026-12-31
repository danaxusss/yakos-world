import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../l10n/generated/app_localizations.dart';
import '../l10n/generated/app_localizations_ar.dart';
import '../l10n/generated/app_localizations_en.dart';
import '../l10n/generated/app_localizations_fr.dart';
import 'cast.dart';

/// The app's texts with the names of [cast]: screens keep asking for
/// `storyFatiApple1` and read about whoever has Fati's place.
mixin CastText on AppLocalizations {
  Cast get cast;

  /// The character's own name, whoever plays them.
  String ownName(GameCharacter character) => switch (character) {
    GameCharacter.yako => super.storyNameYako,
    GameCharacter.fati => super.storyNameFati,
    GameCharacter.jasmine => super.storyNameJasmine,
    GameCharacter.jawhar => super.storyNameJawhar,
    GameCharacter.lyna => super.storyNameLyna,
  };

  String _name(GameCharacter role, String plain) =>
      cast.playing(role) == role ? plain : ownName(cast.playing(role));

  String _line(String key, String plain) {
    final line = cast.line(key);
    if (line == null) return plain;
    final who = line.who;
    final name = who.isEmpty ? '' : ownName(who.first);
    final other = who.length < 2 ? '' : ownName(who[1]);
    final gender = who.isNotEmpty && who.first.girl ? 'girl' : 'boy';
    final together = who.every((c) => c.girl) ? 'girl' : 'boy';
    return switch (line.key) {
      'homeGreeting' => super.homeGreeting,
      'praiseGreat' => super.praiseGreat,
      'castHello' => castHello(name),
      'castFourInARow' => castFourInARow(name),
      'castCode' => castCode(name, gender),
      'castPlayWith' => castPlayWith(name),
      'castTicTacToe' => castTicTacToe(name),
      'castEcho' => castEcho(name),
      'castSleepy' => castSleepy(name, gender),
      'castPillars' => castPillars(name),
      'castRamadan' => castRamadan(name),
      'castDua' => castDua(name),
      'castFeelsTitle' => castFeelsTitle(name, gender),
      'castFeels' => castFeels(name, gender),
      'castAppleTitle' => castAppleTitle(name),
      'castHasApple' => castHasApple(name),
      'castHungry' => castHungry(name, gender),
      'castWhatToDo' => castWhatToDo(name, gender),
      'castEatTogether' => castEatTogether(name, other, together),
      'castBallTitle' => castBallTitle(name),
      'castLovesFootball' => castLovesFootball(name, gender),
      'castWantsTurn' => castWantsTurn(name, gender),
      'castKick' => castKick(name, other, gender),
      'castCountGoals' => castCountGoals(name),
      'castTidyTitle' => castTidyTitle(name, gender),
      'castHelpTidy' => castHelpTidy(name),
      'castThankYou' => castThankYou(name),
      'castHasCookies' => castHasCookies(name, gender),
      'castCarriesFood' => castCarriesFood(name, gender),
      _ => throw StateError('No text for ${line.key}'),
    };
  }

  @override
  String get homeGreeting => _line('homeGreeting', super.homeGreeting);

  @override
  String get valuesFeelingsPraise =>
      _line('valuesFeelingsPraise', super.valuesFeelingsPraise);

  @override
  String get fourInARowInstruction =>
      _line('fourInARowInstruction', super.fourInARowInstruction);

  @override
  String get codeInstruction => _line('codeInstruction', super.codeInstruction);

  @override
  String get tictactoeTitle => _line('tictactoeTitle', super.tictactoeTitle);

  @override
  String get tictactoeInstruction =>
      _line('tictactoeInstruction', super.tictactoeInstruction);

  @override
  String get echoInstruction => _line('echoInstruction', super.echoInstruction);

  @override
  String get sleepGoodbye => _line('sleepGoodbye', super.sleepGoodbye);

  @override
  String get noorPillarsInstruction =>
      _line('noorPillarsInstruction', super.noorPillarsInstruction);

  @override
  String get noorRamadanInstruction =>
      _line('noorRamadanInstruction', super.noorRamadanInstruction);

  @override
  String get noorDuaInstruction =>
      _line('noorDuaInstruction', super.noorDuaInstruction);

  @override
  String get valuesFeelingsTitle =>
      _line('valuesFeelingsTitle', super.valuesFeelingsTitle);

  @override
  String get valuesFeelingsQuestion =>
      _line('valuesFeelingsQuestion', super.valuesFeelingsQuestion);

  @override
  String get storyFatiAppleTitle =>
      _line('storyFatiAppleTitle', super.storyFatiAppleTitle);

  @override
  String get storyFatiApple1 => _line('storyFatiApple1', super.storyFatiApple1);

  @override
  String get storyFatiApple2 => _line('storyFatiApple2', super.storyFatiApple2);

  @override
  String get storyFatiApple3 => _line('storyFatiApple3', super.storyFatiApple3);

  @override
  String get storyFatiApple5 => _line('storyFatiApple5', super.storyFatiApple5);

  @override
  String get storyJawharBallTitle =>
      _line('storyJawharBallTitle', super.storyJawharBallTitle);

  @override
  String get storyJawharBall1 =>
      _line('storyJawharBall1', super.storyJawharBall1);

  @override
  String get storyJawharBall2 =>
      _line('storyJawharBall2', super.storyJawharBall2);

  @override
  String get storyJawharBall3 =>
      _line('storyJawharBall3', super.storyJawharBall3);

  @override
  String get storyJawharBall4 =>
      _line('storyJawharBall4', super.storyJawharBall4);

  @override
  String get storyJawharBall5 =>
      _line('storyJawharBall5', super.storyJawharBall5);

  @override
  String get storyJasmineTidyTitle =>
      _line('storyJasmineTidyTitle', super.storyJasmineTidyTitle);

  @override
  String get storyJasmineTidy2 =>
      _line('storyJasmineTidy2', super.storyJasmineTidy2);

  @override
  String get storyJasmineTidy3 =>
      _line('storyJasmineTidy3', super.storyJasmineTidy3);

  @override
  String get storyJasmineTidy6 =>
      _line('storyJasmineTidy6', super.storyJasmineTidy6);

  @override
  String get storyRamadan4 => _line('storyRamadan4', super.storyRamadan4);

  @override
  String get storyRamadan5 => _line('storyRamadan5', super.storyRamadan5);

  @override
  String get storyNameYako => _name(GameCharacter.yako, super.storyNameYako);

  @override
  String get storyNameFati => _name(GameCharacter.fati, super.storyNameFati);

  @override
  String get storyNameJasmine =>
      _name(GameCharacter.jasmine, super.storyNameJasmine);

  @override
  String get storyNameJawhar =>
      _name(GameCharacter.jawhar, super.storyNameJawhar);

  @override
  String get animCousinFati => _name(GameCharacter.fati, super.animCousinFati);

  @override
  String get animCousinJasmine =>
      _name(GameCharacter.jasmine, super.animCousinJasmine);

  @override
  String get animCousinJawhar =>
      _name(GameCharacter.jawhar, super.animCousinJawhar);

  @override
  String get animCousinLyna => _name(GameCharacter.lyna, super.animCousinLyna);

  @override
  String get storyNameLyna => _name(GameCharacter.lyna, super.storyNameLyna);
}

class _CastEn extends AppLocalizationsEn with CastText {
  _CastEn(this.cast);
  @override
  final Cast cast;
}

class _CastAr extends AppLocalizationsAr with CastText {
  _CastAr(this.cast);
  @override
  final Cast cast;
}

class _CastFr extends AppLocalizationsFr with CastText {
  _CastFr(this.cast);
  @override
  final Cast cast;
}

/// The texts for [locale] with the names of [cast].
AppLocalizations castLocalizations(Locale locale, Cast cast) =>
    switch (locale.languageCode) {
      'ar' => _CastAr(cast),
      'fr' => _CastFr(cast),
      _ => _CastEn(cast),
    };

/// Loads [castLocalizations] wherever `AppLocalizations` is asked for.
class CastTextDelegate extends LocalizationsDelegate<AppLocalizations> {
  const CastTextDelegate(this.cast);

  final Cast cast;

  /// The app's delegates, with this one in place of the plain texts.
  static List<LocalizationsDelegate<dynamic>> all(Cast cast) => [
    CastTextDelegate(cast),
    for (final d in AppLocalizations.localizationsDelegates)
      if (d != AppLocalizations.delegate) d,
  ];

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.delegate.isSupported(locale);

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(castLocalizations(locale, cast));

  @override
  bool shouldReload(CastTextDelegate old) => old.cast != cast;
}
