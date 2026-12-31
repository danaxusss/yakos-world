import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../app/theme.dart';
import '../audio/sounds.dart';
import '../audio/voice.dart';
import '../characters/cast.dart';
import '../characters/cast_scope.dart';
import '../characters/cast_text.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/big_round_button.dart';
import '../widgets/micro_motion.dart';

/// "Who do you want to be?": the child picks the main character by tapping
/// a picture, then the big tick. Shown before a child's first game, and from
/// the home screen to change.
class HeroPickerScreen extends StatelessWidget {
  const HeroPickerScreen({super.key});

  @override
  // Everyone looks like themselves here, whoever is playing now.
  Widget build(BuildContext context) =>
      const LocalCast(cast: Cast.standard, child: _HeroPicker());
}

class _HeroPicker extends StatefulWidget {
  const _HeroPicker();

  @override
  State<_HeroPicker> createState() => _HeroPickerState();
}

class _HeroPickerState extends State<_HeroPicker> {
  GameCharacter? _picked;
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    _picked = AppServices.of(context).settings.cast.hero;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _say(AppLocalizations.of(context).heroTitle, 'heroTitle');
    });
  }

  void _say(String text, String clip) {
    final lang = Localizations.localeOf(context).languageCode;
    AppServices.of(context).voice.say(
      Utterance(text, clips: ['assets/audio/$lang/ui/$clip.mp3']),
      language: lang,
    );
  }

  String _name(GameCharacter c) =>
      (AppLocalizations.of(context) as CastText).ownName(c);

  void _pick(GameCharacter c) {
    setState(() => _picked = c);
    AppServices.of(context).sounds.play(Sfx.tap);
    _say(_name(c), c.nameClip);
  }

  Future<void> _confirm() async {
    final services = AppServices.of(context);
    final navigator = Navigator.of(context);
    services.sounds.play(Sfx.star);
    await services.settings.chooseHero(_picked!);
    // Before the first game the app itself moves on to the map.
    if (navigator.canPop()) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final picked = _picked!;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth > box.maxHeight;
            final preview = _Preview(
              character: picked,
              name: _name(picked),
              confirm: BigRoundButton(
                icon: Icons.check_rounded,
                label: l10n.heroConfirm(_name(picked)),
                color: YakoColors.olive,
                onPressed: _confirm,
              ),
            );
            final choices = GridView(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 210,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              children: [
                for (final c in GameCharacter.values)
                  _Choice(
                    character: c,
                    name: _name(c),
                    selected: c == picked,
                    onTap: () => _pick(c),
                  ),
              ],
            );
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    l10n.heroTitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                Expanded(
                  child: Flex(
                    direction: wide ? Axis.horizontal : Axis.vertical,
                    children: [
                      Expanded(flex: 2, child: preview),
                      Expanded(flex: 3, child: choices),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The picked character, big and waving, beside the tick.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.character,
    required this.name,
    required this.confirm,
  });

  final GameCharacter character;
  final String name;
  final Widget confirm;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            children: [
              Expanded(
                child: PopIn(
                  key: ValueKey(character),
                  child: Image.asset(
                    character.wavingPicture,
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomCenter,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              Text(name, style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
        ),
        confirm,
      ],
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.character,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final GameCharacter character;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: name,
    child: Squishy(
      child: Material(
        color: selected ? const Color(0xFFFFF3B0) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(
            width: selected ? 6 : 3,
            color: selected ? YakoColors.olive : YakoColors.sand,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Image.asset(
              character.portrait,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    ),
  );
}
