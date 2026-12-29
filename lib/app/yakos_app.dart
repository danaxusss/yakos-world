import 'package:material_ui/material_ui.dart';

import '../audio/background_music.dart';
import '../intro/logo_intro.dart';
import '../l10n/generated/app_localizations.dart';
import '../parent/sleep_screen.dart';
import '../screens/home_screen.dart';
import '../screens/welcome_screen.dart';
import '../widgets/big_pointer.dart';
import '../widgets/ui_scale.dart';
import 'app_services.dart';
import 'theme.dart';
import 'transitions.dart';

class YakosApp extends StatefulWidget {
  const YakosApp({super.key, required this.settings, this.intro = false});

  final AppSettings settings;

  /// Whether to open with the logo animation.
  final bool intro;

  @override
  State<YakosApp> createState() => _YakosAppState();
}

class _YakosAppState extends State<YakosApp> {
  final WhooshObserver _whoosh = WhooshObserver();
  late bool _intro = widget.intro;

  AppSettings get settings => widget.settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final locale = settings.locale;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          navigatorObservers: [_whoosh],
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: yakoTheme(locale, highContrast: settings.parent.highContrast),
          highContrastTheme: yakoTheme(locale, highContrast: true),
          builder: (context, child) => BigPointer(
            size: settings.parent.pointerSize,
            child: UiScale(child: PlayTimeGate(child: child!)),
          ),
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: KeyedSubtree(
              key: ValueKey(_intro),
              child: _intro
                  ? LogoIntro(onDone: () => setState(() => _intro = false))
                  : settings.profiles.isEmpty
                  ? const WelcomeScreen()
                  : const BackgroundMusic(child: HomeScreen()),
            ),
          ),
        );
      },
    );
  }
}
