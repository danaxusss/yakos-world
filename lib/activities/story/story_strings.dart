// Generated from the story texts; keep in sync with lib/l10n/app_en.arb.
import '../../l10n/generated/app_localizations.dart';

/// Every ARB message a story pack may name, by key: titles, narrated
/// lines, picture-choice labels and feedback.
final Map<String, String Function(AppLocalizations l10n)> storyStrings = {
  'storyFatiAppleTitle': (l) => l.storyFatiAppleTitle,
  'storyJawharBallTitle': (l) => l.storyJawharBallTitle,
  'storyJasmineTidyTitle': (l) => l.storyJasmineTidyTitle,
  'storyRamadanTitle': (l) => l.storyRamadanTitle,
  'storyKindPraise': (l) => l.storyKindPraise,
  'storyThinkAgain': (l) => l.storyThinkAgain,
  'storyKindShown': (l) => l.storyKindShown,
  'storyGoodChoice': (l) => l.storyGoodChoice,
  'storyTheEnd': (l) => l.storyTheEnd,
  'storyOptionShare': (l) => l.storyOptionShare,
  'storyOptionKeep': (l) => l.storyOptionKeep,
  'storyOptionWalkAway': (l) => l.storyOptionWalkAway,
  'storyOptionGiveTurn': (l) => l.storyOptionGiveTurn,
  'storyOptionKeepPlaying': (l) => l.storyOptionKeepPlaying,
  'storyOptionTidy': (l) => l.storyOptionTidy,
  'storyOptionRedBook': (l) => l.storyOptionRedBook,
  'storyOptionBlueBook': (l) => l.storyOptionBlueBook,
  'storyOptionGreenBook': (l) => l.storyOptionGreenBook,
  'storyNameYako': (l) => l.storyNameYako,
  'storyNameFati': (l) => l.storyNameFati,
  'storyNameJasmine': (l) => l.storyNameJasmine,
  'storyNameJawhar': (l) => l.storyNameJawhar,
  'storyFatiApple1': (l) => l.storyFatiApple1,
  'storyFatiApple2': (l) => l.storyFatiApple2,
  'storyFatiApple3': (l) => l.storyFatiApple3,
  'storyFatiApple4': (l) => l.storyFatiApple4,
  'storyFatiApple5': (l) => l.storyFatiApple5,
  'storyFatiApple6': (l) => l.storyFatiApple6,
  'storyJawharBall1': (l) => l.storyJawharBall1,
  'storyJawharBall2': (l) => l.storyJawharBall2,
  'storyJawharBall3': (l) => l.storyJawharBall3,
  'storyJawharBall4': (l) => l.storyJawharBall4,
  'storyJawharBall5': (l) => l.storyJawharBall5,
  'storyJawharBall6': (l) => l.storyJawharBall6,
  'storyJasmineTidy1': (l) => l.storyJasmineTidy1,
  'storyJasmineTidy2': (l) => l.storyJasmineTidy2,
  'storyJasmineTidy3': (l) => l.storyJasmineTidy3,
  'storyJasmineTidy4': (l) => l.storyJasmineTidy4,
  'storyJasmineTidy5': (l) => l.storyJasmineTidy5,
  'storyJasmineTidy6': (l) => l.storyJasmineTidy6,
  'storyRamadan1': (l) => l.storyRamadan1,
  'storyRamadan2': (l) => l.storyRamadan2,
  'storyRamadan3': (l) => l.storyRamadan3,
  'storyRamadan4': (l) => l.storyRamadan4,
  'storyRamadan5': (l) => l.storyRamadan5,
  'storyRamadan6': (l) => l.storyRamadan6,
};

/// The text of [key] in the current language, or the key itself if a pack
/// names an unknown message (caught by the content tests).
String storyText(AppLocalizations l10n, String key) =>
    storyStrings[key]?.call(l10n) ?? key;
