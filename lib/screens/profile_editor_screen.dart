import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../data/app_database.dart';
import '../l10n/generated/app_localizations.dart';
import '../profiles/age_band.dart';
import '../profiles/age_band_labels.dart';
import '../profiles/avatars.dart';

/// Parent form to add or edit a child profile.
class ProfileEditorScreen extends StatefulWidget {
  const ProfileEditorScreen({super.key, this.profile});

  /// Null to add a new child.
  final Profile? profile;

  @override
  State<ProfileEditorScreen> createState() => _ProfileEditorScreenState();
}

class _ProfileEditorScreenState extends State<ProfileEditorScreen> {
  late final TextEditingController _name = TextEditingController(
    text: widget.profile?.name ?? '',
  );
  late AgeBand _band = widget.profile == null
      ? AgeBand.curiousMinds
      : AgeBand.fromName(widget.profile!.ageBand);
  late int _avatar = widget.profile?.avatar ?? 0;

  bool get _valid => _name.text.trim().isNotEmpty;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final settings = AppServices.of(context).settings;
    final existing = widget.profile;
    if (existing == null) {
      await settings.addProfile(
        name: _name.text,
        ageBand: _band,
        avatar: _avatar,
      );
    } else {
      await settings.updateProfile(
        existing.copyWith(
          name: _name.text,
          ageBand: _band.name,
          avatar: _avatar,
        ),
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final settings = AppServices.of(context).settings;
    final profile = widget.profile!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteChildTitle(profile.name)),
        content: Text(l10n.deleteChildBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.deleteButton),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await settings.deleteProfile(profile.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.profile == null ? l10n.addChild : l10n.editChild),
        actions: [
          if (widget.profile != null)
            IconButton(
              tooltip: l10n.deleteButton,
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            maxLength: 30,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: l10n.childName),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Text(l10n.ageBandSetting, style: textTheme.titleMedium),
          RadioGroup<AgeBand>(
            groupValue: _band,
            onChanged: (band) => setState(() => _band = band ?? _band),
            child: Column(
              children: [
                for (final band in AgeBand.values)
                  RadioListTile<AgeBand>(
                    value: band,
                    title: Text(band.label(l10n)),
                  ),
              ],
            ),
          ),
          Text(l10n.toddlerModeNote, style: textTheme.bodySmall),
          const SizedBox(height: 16),
          Text(l10n.avatarSetting, style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < avatars.length; i++)
                Semantics(
                  selected: i == _avatar,
                  button: true,
                  child: GestureDetector(
                    onTap: () => setState(() => _avatar = i),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          width: 4,
                          color: i == _avatar
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                        ),
                      ),
                      child: AvatarCircle(i, size: 64),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _valid ? _save : null,
            child: Text(l10n.saveButton),
          ),
        ],
      ),
    );
  }
}
