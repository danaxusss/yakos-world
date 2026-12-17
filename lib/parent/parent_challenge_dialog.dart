import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'parent_challenge.dart';

/// Shows the maths question of the parent gate. Returns true only when the
/// right answer was picked; a wrong answer or closing the dialog returns
/// false.
Future<bool> showParentChallenge(BuildContext context, {Random? random}) async {
  final passed = await showDialog<bool>(
    context: context,
    builder: (_) =>
        ParentChallengeDialog(challenge: ParentChallenge.random(random)),
  );
  return passed ?? false;
}

class ParentChallengeDialog extends StatelessWidget {
  const ParentChallengeDialog({super.key, required this.challenge});

  final ParentChallenge challenge;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.parentChallengeTitle),
      content: Text(
        l10n.parentChallengeQuestion(
          l10n.numberWord('${challenge.a}'),
          l10n.numberWord('${challenge.b}'),
        ),
        style: Theme.of(context).textTheme.titleLarge,
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        for (final choice in challenge.choices)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(challenge.check(choice)),
            child: Text('$choice'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelButton),
        ),
      ],
    );
  }
}
