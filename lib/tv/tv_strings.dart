import 'package:flutter/widgets.dart';

import '../app/app_services.dart';
import '../audio/voice.dart';

/// Speaks an ARB line of Yako TV; [key] names its clip.
Future<void> sayTvLine(BuildContext context, String text, String key) {
  final language = Localizations.localeOf(context).languageCode;
  return AppServices.of(context).voice.say(
    Utterance(text, clips: ['assets/audio/$language/ui/$key.mp3']),
    language: language,
  );
}
