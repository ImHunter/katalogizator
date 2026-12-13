import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_settings.dart';
import '../../core/settings/settings_storage.dart';
import '../../l10n/app_localizations.dart';

/// Версия показывается в разделе «О программе».
const String kAppVersion = '1.0.0';

/// Экран настроек: язык интерфейса и тема оформления.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppSettings settings = context.watch<AppSettings>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        children: <Widget>[
          _SectionHeader(title: l10n.languageSection),
          _ChoiceTile(
            title: l10n.languageSystem,
            selected: settings.locale == null,
            onTap: () => settings.selectLocale(null),
          ),
          _ChoiceTile(
            title: l10n.languageEnglish,
            selected: settings.locale?.languageCode == 'en',
            onTap: () => settings.selectLocale(const Locale('en')),
          ),
          _ChoiceTile(
            title: l10n.languageRussian,
            selected: settings.locale?.languageCode == 'ru',
            onTap: () => settings.selectLocale(const Locale('ru')),
          ),
          const Divider(height: 32),
          _SectionHeader(title: l10n.themeSection),
          _ChoiceTile(
            title: l10n.themeSystem,
            selected: settings.themeMode == ThemeMode.system,
            onTap: () => settings.selectThemeMode(ThemeMode.system),
          ),
          _ChoiceTile(
            title: l10n.themeLight,
            selected: settings.themeMode == ThemeMode.light,
            onTap: () => settings.selectThemeMode(ThemeMode.light),
          ),
          _ChoiceTile(
            title: l10n.themeDark,
            selected: settings.themeMode == ThemeMode.dark,
            onTap: () => settings.selectThemeMode(ThemeMode.dark),
          ),
          const Divider(height: 32),
          _SectionHeader(title: l10n.photoStorageSection),
          _ChoiceTile(
            title: l10n.photoStorageDatabase,
            selected:
                settings.photoStorage == PhotoStorageMode.database,
            onTap: () =>
                settings.selectPhotoStorage(PhotoStorageMode.database),
          ),
          _ChoiceTile(
            title: l10n.photoStorageFileSystem,
            selected:
                settings.photoStorage == PhotoStorageMode.fileSystem,
            onTap: () =>
                settings.selectPhotoStorage(PhotoStorageMode.fileSystem),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              l10n.photoStorageNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const Divider(height: 32),
          _SectionHeader(title: l10n.aboutSection),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.appTitle),
            subtitle: Text(l10n.versionLabel(kAppVersion)),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title),
      onTap: onTap,
      trailing: selected
          ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
          : null,
    );
  }
}
