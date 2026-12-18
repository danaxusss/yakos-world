import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/widgets/answer_feedback.dart';
import 'package:yakos_world/widgets/round_progress.dart';

Widget _host(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(child: child),
);

void main() {
  test('the bounce peaks, then rests a little bigger', () {
    expect(AnswerFeedback.bounceScale(0), 1);
    expect(AnswerFeedback.bounceScale(0.3), closeTo(1.18, 0.001));
    expect(AnswerFeedback.bounceScale(1), 1.06);
  });

  test('the wobble is gentle and comes back to rest', () {
    for (var t = 0.0; t <= 1; t += 0.05) {
      final w = AnswerFeedback.wobbleAt(t);
      expect(w.turn.abs(), lessThan(0.07));
      expect(w.dx.abs(), lessThan(0.05));
    }
    expect(AnswerFeedback.wobbleAt(1).turn, 0);
  });

  testWidgets('a right answer gets a tick; a wrong one never does', (
    tester,
  ) async {
    Widget card({bool correct = false, int wrongs = 0}) => _host(
      AnswerFeedback(
        correct: correct,
        wrongs: wrongs,
        child: const SizedBox.square(dimension: 100),
      ),
    );
    await tester.pumpWidget(card());
    await tester.pumpWidget(card(wrongs: 1));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    await tester.pumpWidget(card(correct: true, wrongs: 1));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('the pulse stops by itself so screens settle', (tester) async {
    await tester.pumpWidget(
      _host(const Pulse(child: SizedBox.square(dimension: 80))),
    );
    await tester.pump(const Duration(milliseconds: 400));
    final scale = tester.widget<ScaleTransition>(
      find.byType(ScaleTransition),
    );
    expect(scale.scale.value, greaterThan(1));
    await tester.pumpAndSettle();
  });

  testWidgets('progress shows done marks and empty rings apart', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const RoundProgress(total: 5, done: 2, icon: Icons.pets_rounded)),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.pets_rounded), findsNWidgets(2));
    expect(find.byKey(const ValueKey('todo')), findsNWidgets(3));
  });
}
