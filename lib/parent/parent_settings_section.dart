import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../intro/logo_intro.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/big_pointer.dart';
import 'kid_lock.dart';
import 'parent_settings.dart';

/// Play settings in the parent area: daily time, Noor Garden, games for
/// every age, sound, contrast and mouse pointer size.
class ParentSettingsSection extends StatelessWidget {
  const ParentSettingsSection({super.key, this.kidLock});

  /// The computer kid lock; defaults to [KidLock.instance].
  final KidLock? kidLock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final parent = AppServices.of(context).settings.parent;
    final lock = kidLock ?? KidLock.instance;
    return ListenableBuilder(
      listenable: parent,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.playSettings,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: Text(l10n.dailyLimitSetting),
            subtitle: Text(l10n.dailyLimitNote),
            trailing: DropdownButton<int>(
              // -1 stands for "by age" in the menu.
              value: parent.dailyLimitChoice ?? -1,
              onChanged: (v) => parent.setDailyLimit(v == -1 ? null : v),
              items: [
                DropdownMenuItem(value: -1, child: Text(l10n.limitByAge)),
                for (final m in ParentSettings.limitChoices)
                  DropdownMenuItem(
                    value: m,
                    child: Text(m == 0 ? l10n.noLimit : l10n.minutes(m)),
                  ),
              ],
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.mosque_outlined),
            title: Text(l10n.noorGardenSetting),
            subtitle: Text(l10n.noorGardenNote),
            value: parent.noorGarden,
            onChanged: parent.setNoorGarden,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.apps_rounded),
            title: Text(l10n.allGamesSetting),
            subtitle: Text(l10n.allGamesNote),
            value: parent.allGames,
            onChanged: parent.setAllGames,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.volume_up_outlined),
            title: Text(l10n.soundSetting),
            value: parent.sound,
            onChanged: parent.setSound,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.contrast),
            title: Text(l10n.highContrastSetting),
            value: parent.highContrast,
            onChanged: parent.setHighContrast,
          ),
          if (PointerSize.supported)
            ListTile(
              leading: const Icon(Icons.mouse_outlined),
              title: Text(l10n.pointerSizeSetting),
              subtitle: Text(l10n.pointerSizeNote),
              trailing: DropdownButton<PointerSize>(
                value: parent.pointerSize,
                onChanged: (v) => parent.setPointerSize(v!),
                items: [
                  for (final size in PointerSize.values)
                    DropdownMenuItem(
                      value: size,
                      child: Text(switch (size) {
                        PointerSize.normal => l10n.pointerNormal,
                        PointerSize.big => l10n.pointerBig,
                        PointerSize.bigger => l10n.pointerBigger,
                        PointerSize.huge => l10n.pointerHuge,
                      }),
                    ),
                ],
              ),
            ),
          if (lock.supported) ...[
            SwitchListTile(
              secondary: const Icon(Icons.lock_outline),
              title: Text(l10n.kidLockSetting),
              subtitle: Text(l10n.kidLockNote),
              value: parent.kidLock,
              onChanged: parent.setKidLock,
            ),
            ListTile(
              leading: const Icon(Icons.power_settings_new),
              title: Text(l10n.closeAppButton),
              onTap: () => LogoOutro.playAndQuit(context, lock),
            ),
          ],
        ],
      ),
    );
  }
}
