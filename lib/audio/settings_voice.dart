import '../parent/parent_settings.dart';
import 'voice.dart';

/// Passes speech to [inner] only while the parent has sound on.
class SettingsVoice implements Voice {
  SettingsVoice(this.inner, this.settings) {
    settings.addListener(_onChange);
  }

  final Voice inner;
  final ParentSettings settings;

  void _onChange() {
    if (!settings.sound) inner.stop();
  }

  @override
  Future<void> say(Utterance utterance, {required String language}) async {
    if (!settings.sound) return;
    await inner.say(utterance, language: language);
  }

  @override
  Future<void> stop() => inner.stop();

  @override
  Future<void> dispose() async {
    settings.removeListener(_onChange);
    await inner.dispose();
  }
}
