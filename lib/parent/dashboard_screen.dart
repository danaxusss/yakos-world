import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../app/theme.dart';
import '../data/app_database.dart';
import '../l10n/generated/app_localizations.dart';
import '../profiles/age_band.dart';
import '../profiles/age_band_labels.dart';
import '../profiles/avatars.dart';
import 'progress_summary.dart';

/// Parent dashboard: each child's play time this week and their skills.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final services = AppServices.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.progressTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final profile in services.settings.profiles)
            ChildProgressCard(profile: profile),
          if (services.settings.profiles.isEmpty) Text(l10n.noChildrenYet),
          const SizedBox(height: 8),
          Text(l10n.progressPrivacyNote),
        ],
      ),
    );
  }
}

class ChildProgressCard extends StatelessWidget {
  const ChildProgressCard({super.key, required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final db = AppServices.of(context).db;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<ProgressSummary>(
          future: ProgressSummary.load(db, profile.id),
          builder: (context, snapshot) {
            final summary = snapshot.data;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AvatarCircle(profile.avatar, size: 48),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(AgeBand.fromName(profile.ageBand).label(l10n)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (summary == null)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  const SizedBox(height: 12),
                  Text(
                    l10n.playTimeSummary(
                      summary.today.inMinutes,
                      summary.weekTotal.inMinutes,
                    ),
                  ),
                  const SizedBox(height: 8),
                  WeekBars(week: summary.week),
                  const SizedBox(height: 12),
                  _SkillList(
                    title: l10n.skillsMastered(summary.mastered.length),
                    skills: summary.mastered,
                    color: YakoColors.olive,
                  ),
                  _SkillList(
                    title: l10n.skillsPractising(summary.practising.length),
                    skills: summary.practising,
                    color: YakoColors.sea,
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Seven small bars, one per day, with the weekday under each.
class WeekBars extends StatelessWidget {
  const WeekBars({super.key, required this.week, this.height = 64});

  final List<(DateTime, Duration)> week;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final most = week.fold<int>(
      1,
      (m, d) => d.$2.inSeconds > m ? d.$2.inSeconds : m,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (date, played) in week)
          Expanded(
            child: Semantics(
              label:
                  '${DateFormat.EEEE(locale).format(date)}: '
                  '${l10n.minutes(played.inMinutes)}',
              excludeSemantics: true,
              child: Column(
                children: [
                  Container(
                    height: 4 + (height - 4) * played.inSeconds / most,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: YakoColors.terracotta,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(DateFormat.E(locale).format(date)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SkillList extends StatelessWidget {
  const _SkillList({
    required this.title,
    required this.skills,
    required this.color,
  });

  final String title;
  final List<SkillRef> skills;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final skill in skills)
                Chip(
                  side: BorderSide(color: color),
                  label: Text(
                    '${l10n.skillKind(skill.kind)}'
                    '${skill.language == null ? '' : ' (${skill.language!.toUpperCase()})'}'
                    ': ${skill.item}',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
