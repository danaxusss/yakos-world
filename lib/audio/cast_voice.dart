import '../app/app_services.dart';
import 'voice.dart';

/// Says the lines with the names of the child's cast: where a clip names
/// Yako and the child plays as Fati, the clip about Fati is asked for. While
/// a clip is not recorded yet, the device voice reads the text.
class CastVoice implements Voice {
  const CastVoice(this.inner, this.settings);

  final Voice inner;
  final AppSettings settings;

  static final RegExp _ui = RegExp(r'^(assets/audio/\w+/ui/)(\w+)\.mp3$');

  String _clip(String clip) {
    final m = _ui.firstMatch(clip);
    if (m == null) return clip;
    final line = settings.cast.line(m[2]!);
    return line == null ? clip : '${m[1]}${line.clip}.mp3';
  }

  @override
  Future<void> say(Utterance utterance, {required String language}) =>
      inner.say(
        Utterance(
          utterance.text,
          clips: [for (final c in utterance.clips) _clip(c)],
        ),
        language: language,
      );

  @override
  Future<void> stop() => inner.stop();

  @override
  Future<void> dispose() => inner.dispose();
}
