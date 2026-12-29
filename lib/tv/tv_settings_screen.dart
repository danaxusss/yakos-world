import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../l10n/generated/app_localizations.dart';
import '../parent/kid_lock.dart';
import '../parent/parent_settings.dart';
import 'tv_library.dart';
import 'tv_video_picture.dart';

/// Asks the device for videos; tests replace it.
typedef PickVideos = Future<List<XFile>> Function();

/// Parent area page for Yako TV: on or off, watch time, and the videos.
class TvSettingsScreen extends StatefulWidget {
  const TvSettingsScreen({super.key, this.pickVideos});

  final PickVideos? pickVideos;

  @override
  State<TvSettingsScreen> createState() => _TvSettingsScreenState();
}

class _TvSettingsScreenState extends State<TvSettingsScreen> {
  bool _adding = false;

  Future<List<XFile>> _pick() async {
    // The Mac and Linux kid locks would cover the file window or take its
    // keys. On Windows it opens on top of the app.
    final lock = KidLock.instance;
    final locked =
        AppServices.of(context).settings.parent.kidLock && !kDebugMode;
    final unlock =
        lock.supported &&
        locked &&
        defaultTargetPlatform != TargetPlatform.windows;
    if (unlock) await lock.setLocked(false);
    try {
      return await openFiles(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Video',
            extensions: TvLibrary.extensions,
            mimeTypes: ['video/mp4', 'video/x-m4v', 'video/quicktime'],
            uniformTypeIdentifiers: [
              'public.mpeg-4',
              'com.apple.m4v-video',
              'com.apple.quicktime-movie',
            ],
            webWildCards: ['video/*'],
          ),
        ],
      );
    } finally {
      if (unlock) await lock.setLocked(true);
    }
  }

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final library = AppServices.of(context).tv;
    setState(() => _adding = true);
    var failed = const <String>[];
    try {
      final videos = await (widget.pickVideos ?? _pick)();
      failed = await library.add(videos);
    } catch (e) {
      debugPrint('No videos picked: $e');
      messenger.showSnackBar(SnackBar(content: Text(l10n.tvPickerFailed)));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
    if (failed.isNotEmpty) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.tvAddFailed(failed.join(', ')))),
      );
    }
  }

  Future<void> _rename(AddedVideo video) async {
    final library = AppServices.of(context).tv;
    final title = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(title: video.title),
    );
    if (title != null) await library.rename(video, title);
  }

  Future<void> _delete(AddedVideo video) async {
    final l10n = AppLocalizations.of(context);
    final library = AppServices.of(context).tv;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.tvDeleteTitle(video.title)),
        content: Text(l10n.tvDeleteNote),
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
    if (sure ?? false) await library.remove(video);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final services = AppServices.of(context);
    final parent = services.settings.parent;
    final library = services.tv;
    final language = Localizations.localeOf(context).languageCode;
    final heading = Theme.of(context).textTheme.titleLarge;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tvTitle)),
      body: ListenableBuilder(
        listenable: Listenable.merge([parent, library]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SwitchListTile(
              secondary: const Icon(Icons.live_tv_rounded),
              title: Text(l10n.tvShowSetting),
              value: parent.tv,
              onChanged: parent.setTv,
            ),
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: Text(l10n.tvLimitSetting),
              subtitle: Text(l10n.tvLimitNote),
              trailing: DropdownButton<int>(
                // -1 stands for "by age" in the menu.
                value: parent.tvLimitChoice ?? -1,
                onChanged: (v) => parent.setTvLimit(v == -1 ? null : v),
                items: [
                  DropdownMenuItem(value: -1, child: Text(l10n.tvLimitByAge)),
                  for (final m in ParentSettings.tvLimitChoices)
                    DropdownMenuItem(
                      value: m,
                      child: Text(m == 0 ? l10n.noLimit : l10n.minutes(m)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(l10n.tvYourVideos, style: heading),
            const SizedBox(height: 8),
            Text(l10n.tvAddNote),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.icon(
                onPressed: _adding ? null : _add,
                icon: _adding
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.video_call_outlined),
                label: Text(_adding ? l10n.tvAdding : l10n.tvAddVideos),
              ),
            ),
            const SizedBox(height: 8),
            for (final video in library.added)
              ListTile(
                leading: _thumb(video),
                title: Text(video.title),
                subtitle: Text(l10n.tvMegabytes((video.bytes / 1e6).ceil())),
                onTap: () => _rename(video),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: l10n.tvRename,
                      onPressed: () => _rename(video),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: l10n.deleteButton,
                      onPressed: () => _delete(video),
                    ),
                  ],
                ),
              ),
            if (library.included.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(l10n.tvIncludedVideos, style: heading),
              for (final video in library.included)
                SwitchListTile(
                  secondary: _thumb(video),
                  title: Text(video.titleIn(language)),
                  value: !library.isHidden(video),
                  onChanged: (on) => library.setHidden(video, !on),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _thumb(TvVideo video) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: SizedBox(
      width: 80,
      height: 48,
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(width: 160, height: 96, child: TvVideoPicture(video)),
      ),
    ),
  );
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.title});

  final String title;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _text = TextEditingController(
    text: widget.title,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_text.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.tvRename),
      content: TextField(
        controller: _text,
        autofocus: true,
        maxLength: 60,
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.saveButton)),
      ],
    );
  }
}
