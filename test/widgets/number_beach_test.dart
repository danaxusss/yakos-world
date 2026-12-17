import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/number_choice/beach_scenes.dart';
import 'package:yakos_world/activities/number_choice/clock_face.dart';
import 'package:yakos_world/activities/number_choice/dirham_coins.dart';
import 'package:yakos_world/activities/number_choice/number_choice_screen.dart';
import 'package:yakos_world/profiles/age_band.dart';

import 'app_test.dart' show pumpApp;
import 'creative_islands_test.dart' show open;

void main() {
  setUp(rootBundle.clear);

  for (final (language, island, title, question, scene) in [
    (
      'en',
      'Number Beach',
      'Take away',
      'Some shells rolled away. How many are left?',
      ShellTakeAway,
    ),
    (
      'en',
      'Number Beach',
      'What time is it?',
      'Look at the clock. What time is it?',
      ClockScene,
    ),
    (
      'en',
      'Number Beach',
      'Dirham shop',
      'How many dirhams are there?',
      DirhamPile,
    ),
    (
      'ar',
      'شاطئ الأرقام',
      'اِطْرَحِ الأَصْداف',
      'تَدَحْرَجَتْ بَعْضُ الأَصْدافِ بَعيدًا. كَمْ صَدَفَةً بَقِيَتْ؟',
      ShellTakeAway,
    ),
    (
      'ar',
      'شاطئ الأرقام',
      'كَمِ السّاعَة؟',
      'اُنْظُرْ إلى السّاعَة. كَمِ السّاعَةُ الآن؟',
      ClockScene,
    ),
    (
      'fr',
      'La plage des nombres',
      'La boutique des dirhams',
      'Combien de dirhams y a-t-il ?',
      DirhamPile,
    ),
  ]) {
    testWidgets('$title ($language) asks its question', (tester) async {
      final (_, voice, _) = await pumpApp(
        tester,
        language: language,
        children: const [('Yaakoub', AgeBand.brightStars)],
      );
      await open(tester, island, title, settle: false);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(NumberChoiceScreen), findsOneWidget);
      expect(voice.said.last, question);
      expect(find.byType(scene), findsOneWidget);
      // Let the scene's animations finish.
      await tester.pump(const Duration(seconds: 2));
    });
  }
}
