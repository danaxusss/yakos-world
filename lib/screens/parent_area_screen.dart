import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../l10n/generated/app_localizations.dart';
import '../parent/credits_screen.dart';
import '../parent/dashboard_screen.dart';
import '../parent/parent_settings_section.dart';
import '../parent/privacy_screen.dart';
import '../profiles/age_band.dart';
import '../profiles/age_band_labels.dart';
import '../profiles/avatars.dart';
import 'profile_editor_screen.dart';
import '../tv/tv_settings_screen.dart';

/// Settings for grown-ups, behind the parent gate.
class ParentAreaScreen extends StatelessWidget {
  const ParentAreaScreen({super.key});

  /// Each language is named in its own language, so a parent can always find
  /// theirs.
  static const Map<String, String> languageNames = {
    'en': 'English',
    'ar': 'العربية',
    'fr': 'Français',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = AppServices.of(context).settings;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.parentAreaTitle)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.insights_outlined),
                title: Text(l10n.progressTitle),
                subtitle: Text(l10n.progressNote),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DashboardScreen(),
                  ),
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.live_tv_rounded),
                title: Text(l10n.tvTitle),
                subtitle: Text(l10n.tvSettingsNote),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const TvSettingsScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              l10n.childrenSetting,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            for (final profile in settings.profiles)
              ListTile(
                leading: AvatarCircle(profile.avatar, size: 44),
                title: Text(profile.name),
                subtitle: Text(AgeBand.fromName(profile.ageBand).label(l10n)),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProfileEditorScreen(profile: profile),
                  ),
                ),
              ),
            if (settings.canAddProfile)
              ListTile(
                leading: const Icon(Icons.person_add_alt_1_outlined),
                title: Text(l10n.addChild),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProfileEditorScreen(),
                  ),
                ),
              )
            else
              Text(l10n.maxChildrenNote),
            const SizedBox(height: 24),
            Text(
              l10n.languageSetting,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const LanguagePicker(),
            const SizedBox(height: 24),
            const ParentSettingsSection(),
            const SoundSwitches(),
            const SizedBox(height: 24),
            Text(l10n.draftContentNote),
            ListTile(
              leading: const Icon(Icons.favorite_outline),
              title: Text(l10n.creditsTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CreditsScreen()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(l10n.privacyTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PrivacyScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Radio list of the app languages, each named in its own language.
class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.of(context).settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => RadioGroup<String>(
        groupValue: settings.locale.languageCode,
        onChanged: (code) {
          if (code != null) settings.setLocale(Locale(code));
        },
        child: Column(
          children: [
            for (final locale in supportedAppLocales)
              RadioListTile<String>(
                value: locale.languageCode,
                title: Text(
                  ParentAreaScreen.languageNames[locale.languageCode]!,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Switches for sound effects and background music.
class SoundSwitches extends StatelessWidget {
  const SoundSwitches({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sounds = AppServices.of(context).sounds;
    return ListenableBuilder(
      listenable: sounds,
      builder: (context, _) => Column(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.volume_up_outlined),
            title: Text(l10n.soundEffectsSetting),
            value: sounds.effectsOn,
            onChanged: sounds.setEffectsOn,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.music_note_outlined),
            title: Text(l10n.musicSetting),
            value: sounds.musicOn,
            onChanged: sounds.setMusicOn,
          ),
        ],
      ),
    );
  }
}
