import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../l10n/generated/app_localizations.dart';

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
            Text(
              l10n.languageSetting,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            RadioGroup<String>(
              groupValue: settings.locale.languageCode,
              onChanged: (code) {
                if (code != null) settings.setLocale(Locale(code));
              },
              child: Column(
                children: [
                  for (final locale in supportedAppLocales)
                    RadioListTile<String>(
                      value: locale.languageCode,
                      title: Text(languageNames[locale.languageCode]!),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(l10n.draftContentNote),
          ],
        ),
      ),
    );
  }
}
