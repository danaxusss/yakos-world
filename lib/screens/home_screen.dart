import 'package:material_ui/material_ui.dart';

import '../activities/tap_choice/letter_sounds_screen.dart';
import '../app/app_services.dart';
import '../app/theme.dart';
import '../audio/voice.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/parent_gate.dart';
import '../widgets/yako_image.dart';
import 'parent_area_screen.dart';

/// Yako's home. No words for the child to read: a picture of Yako, who talks
/// when tapped, and one big picture tile per activity.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _lang(BuildContext context) =>
      Localizations.localeOf(context).languageCode;

  void _greet(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lang = _lang(context);
    AppServices.of(context).voice.say(
      Utterance(
        l10n.homeGreeting,
        clips: ['assets/audio/$lang/ui/homeGreeting.mp3'],
      ),
      language: lang,
    );
  }

  void _openLetterSounds(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lang = _lang(context);
    AppServices.of(context).voice.say(
      Utterance(
        l10n.letterSoundsTitle,
        clips: ['assets/audio/$lang/ui/letterSoundsTitle.mp3'],
      ),
      language: lang,
    );
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const LetterSoundsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            PositionedDirectional(
              top: 12,
              end: 12,
              child: ParentGateButton(
                hint: l10n.parentGateHint,
                onUnlocked: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ParentAreaScreen(),
                  ),
                ),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 48,
                  runSpacing: 24,
                  children: [
                    Semantics(
                      button: true,
                      label: l10n.homeGreeting,
                      child: GestureDetector(
                        onTap: () => _greet(context),
                        child: const YakoImage(YakoPose.waving, height: 260),
                      ),
                    ),
                    _ActivityTile(
                      label: l10n.letterSoundsTitle,
                      image: YakoPose.listening.assetPath,
                      color: YakoColors.sea,
                      onTap: () => _openLetterSounds(context),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.label,
    required this.image,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String image;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(32),
        elevation: 4,
        child: InkWell(
          borderRadius: BorderRadius.circular(32),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox.square(
              dimension: 200,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Image.asset(image, excludeFromSemantics: true),
                  const PositionedDirectional(
                    bottom: 0,
                    end: 0,
                    child: Icon(
                      Icons.music_note_rounded,
                      color: Colors.white,
                      size: 48,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
