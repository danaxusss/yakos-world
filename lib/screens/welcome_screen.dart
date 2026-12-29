import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'parent_area_screen.dart';
import 'profile_editor_screen.dart';

/// Welcome illustration (from Nouredine's art, see art/sheets/welcome.png).
const String welcomePicture = 'assets/pictures/scenes/welcome.jpg';

/// First launch, for a parent: pick the language and add the first child.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final picture = ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Image.asset(
        welcomePicture,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    );
    final form = <Widget>[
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
          MaterialPageRoute<void>(builder: (_) => const ProfileEditorScreen()),
        ),
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // A phone held sideways: picture beside the form, so the
            // language choice and "Add a child" are on the first screen.
            if (constraints.maxHeight < 560 &&
                constraints.maxWidth > constraints.maxHeight * 1.3) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    // Yako and his cousins waving in front of the islands.
                    Expanded(child: SizedBox.expand(child: picture)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Center(
                        child: ListView(shrinkWrap: true, children: form),
                      ),
                    ),
                  ],
                ),
              );
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  shrinkWrap: true,
                  children: [
                    // Yako and his cousins waving in front of the islands.
                    // Leaves room for the form on a landscape tablet.
                    SizedBox(
                      height: min(
                        constraints.maxWidth * 9 / 16,
                        min(360, constraints.maxHeight * 0.42),
                      ),
                      child: picture,
                    ),
                    const SizedBox(height: 16),
                    ...form,
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
