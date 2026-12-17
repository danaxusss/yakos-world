import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../parent/sleep_screen.dart';
import '../screens/home_screen.dart';
import '../screens/welcome_screen.dart';
import 'app_services.dart';
import 'theme.dart';

class YakosApp extends StatelessWidget {
  const YakosApp({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final locale = settings.locale;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: yakoTheme(locale, highContrast: settings.parent.highContrast),
          highContrastTheme: yakoTheme(locale, highContrast: true),
          builder: (context, child) => PlayTimeGate(child: child!),
          home: settings.profiles.isEmpty
              ? const WelcomeScreen()
              : const HomeScreen(),
        );
      },
    );
  }
}
