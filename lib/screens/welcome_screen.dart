import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../widgets/yako_image.dart';
import 'parent_area_screen.dart';
import 'profile_editor_screen.dart';

/// First launch, for a parent: pick the language and add the first child.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(24),
              shrinkWrap: true,
              children: [
                const Center(child: YakoImage(YakoPose.waving, height: 180)),
                const SizedBox(height: 16),
                Text(
                  l10n.welcomeTitle,
                  style: textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(l10n.welcomeBody, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                const LanguagePicker(),
                const SizedBox(height: 16),
                FilledButton.icon(
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: Text(l10n.addChild),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ProfileEditorScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
