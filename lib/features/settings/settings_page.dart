import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_languages.dart';
import '../../core/app_settings.dart';
import '../../core/base_screen.dart';
import '../../core/haptics_diagnostics.dart';
import '../../core/legal.dart';
import '../../core/section_header.dart';
import '../../core/settings/settings_storage.dart';
import '../../core/storage/app_storage.dart';
import '../../data/backup/backup_files.dart';
import '../../data/backup/backup_store.dart';
import '../../data/catalog_store.dart';
import '../../data/db/catalog_persistence.dart';
import '../../data/photo_converter.dart';
import '../../l10n/app_localizations.dart';
import 'backup_controller.dart';
import 'backup_export_screens.dart';
import 'backup_formatting.dart';
import 'backup_import_screens.dart';
import 'backup_ui.dart';
import 'backup_widgets.dart';
import 'haptics_diagnostics_page.dart';
import 'privacy_policy_page.dart';
import 'whats_new_page.dart';

/// Версия показывается в разделе «О программе».
const String kAppVersion = '1.7.1';

/// Метка тестовой сборки; пустая — обычный релиз.
const String kAppBuildLabel = String.fromEnvironment('APP_BUILD_LABEL');

/// Короткий хеш коммита тестовой сборки; пустой — не показывается.
const String kAppBuildCommit = String.fromEnvironment('APP_BUILD_COMMIT');

/// Версия для «О программе» с меткой и коммитом тестовой сборки.
String formatAppVersion({
  String version = kAppVersion,
  String buildLabel = kAppBuildLabel,
  String commit = kAppBuildCommit,
}) {
  final String label = buildLabel.isEmpty ? version : buildLabel;
  return commit.isEmpty ? label : '$label · $commit';
}

/// Экран настроек: язык интерфейса и тема оформления.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  /// Переключает режим хранения фото, конвертируя уже сохранённые фото
  /// (FR-40).
  Future<void> _selectPhotoStorage(
    BuildContext context,
    PhotoStorageMode mode,
  ) async {
    final AppSettings settings = context.read<AppSettings>();
    if (settings.photoStorage == mode) {
      return;
    }
    final CatalogStore store = context.read<CatalogStore>();
    final AppStorage storage = context.read<AppStorage>();
    final PhotoConverter converter = PhotoConverter(dataRoot: storage.root);
    if (converter.countToConvert(store, mode) == 0) {
      settings.selectPhotoStorage(mode);
      return;
    }
    await showDialog<PhotoConversionResult>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => _PhotoConversionDialog(
        converter: converter,
        store: store,
        target: mode,
      ),
    );
    // Диалог закрывается только после отчёта (системной «назад» во время
    // конвертации он не закрывается), поэтому режим переключаем всегда.
    settings.selectPhotoStorage(mode);
  }

  Future<void> _exportBackup(
    BuildContext context, {
    bool saveAs = false,
  }) async {
    final BackupController controller = context.read<BackupController>();
    final CatalogData snapshot = context.read<CatalogStore>().snapshot();
    if (_isCatalogEmpty(snapshot)) {
      final bool? proceed = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) {
          final AppLocalizations dialogL10n = AppLocalizations.of(
            dialogContext,
          );
          return AlertDialog(
            title: Text(dialogL10n.backupEmptyExportTitle),
            content: Text(dialogL10n.backupEmptyExportBody),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(dialogL10n.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(dialogL10n.backupContinue),
              ),
            ],
          );
        },
      );
      if (proceed != true || !context.mounted) {
        return;
      }
    }
    if (!saveAs) {
      final bool ready = await ensureBackupFolderForExport(context, controller);
      if (!ready || !context.mounted) {
        return;
      }
    }
    await runBackupExport(
      context,
      controller,
      saveAs: saveAs,
      onImport: (BuildContext context, BackupFileEntry entry) =>
          importBackupEntry(context, controller, entry),
    );
  }

  Future<void> _importBackup(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BackupImportSourceScreen(
          controller: context.read<BackupController>(),
        ),
      ),
    );
  }

  Future<void> _chooseBackupFolder(BuildContext context) async {
    await chooseBackupFolder(context, context.read<BackupController>());
  }

  Future<void> _resetBackupFolder(BuildContext context) async {
    final BackupController controller = context.read<BackupController>();
    await controller.resetBackupFolder();
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).backupFolderResetDone),
      ),
    );
  }

  void _openResults(BuildContext context, ExportRecord record) {
    final BackupController controller = context.read<BackupController>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BackupExportResultsScreen(
          controller: controller,
          record: record,
          onImport: (BuildContext context, BackupFileEntry entry) =>
              importBackupEntry(context, controller, entry),
        ),
      ),
    );
  }

  void _openJournal(BuildContext context) {
    final BackupController controller = context.read<BackupController>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BackupJournalScreen(
          controller: controller,
          onImport: (BuildContext context, BackupFileEntry entry) =>
              importBackupEntry(context, controller, entry),
        ),
      ),
    );
  }

  bool _isCatalogEmpty(CatalogData snapshot) {
    return snapshot.anchors.isEmpty &&
        snapshot.boxes.isEmpty &&
        snapshot.items.isEmpty &&
        snapshot.tagTypes.isEmpty &&
        snapshot.tags.isEmpty &&
        snapshot.photoCount == 0;
  }

  Future<void> _clearCatalog(BuildContext context) async {
    final CatalogStore store = context.read<CatalogStore>();
    final CatalogData snapshot = store.snapshot();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppLocalizations l10n = AppLocalizations.of(dialogContext);
        final ThemeData theme = Theme.of(dialogContext);
        return AlertDialog(
          title: Text(l10n.backupClearConfirmTitle),
          content: Text(
            l10n.backupClearConfirmBody(
              snapshot.anchors.length,
              snapshot.boxes.length,
              snapshot.items.length,
              snapshot.tags.length,
              snapshot.photoCount,
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.backupClearConfirmAction),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    try {
      await store.clearAll();
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).backupClearFailed),
          ),
        );
      }
      return;
    }
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).backupClearDone)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppSettings settings = context.watch<AppSettings>();
    final BackupController backup = context.watch<BackupController>();
    final CatalogStore store = context.watch<CatalogStore>();
    final ThemeData theme = Theme.of(context);
    final ExportRecord? lastExport = backup.lastExport;
    final CatalogData snapshot = store.snapshot();
    final bool catalogEmpty = _isCatalogEmpty(snapshot);
    final String? localeCode = settings.locale?.languageCode;
    final String selectedLanguageCode =
        localeCode != null && isSupportedAppLanguageCode(localeCode)
        ? localeCode
        : kSystemLanguageCode;

    return BaseScreen(
      nfcActive: false,
      title: Text(l10n.settingsTitle),
      body: ListView(
        children: <Widget>[
          _SectionHeader(title: l10n.languageSection, icon: Icons.language),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: DropdownButton<String>(
              key: const ValueKey<String>('language-dropdown'),
              isExpanded: true,
              value: selectedLanguageCode,
              items: <DropdownMenuItem<String>>[
                DropdownMenuItem<String>(
                  value: kSystemLanguageCode,
                  child: Text(l10n.languageSystem),
                ),
                for (final AppLanguage language in kAppLanguages)
                  DropdownMenuItem<String>(
                    value: language.code,
                    child: Text(language.nativeName),
                  ),
              ],
              onChanged: (String? code) {
                if (code == null) {
                  return;
                }
                settings.selectLocale(
                  code == kSystemLanguageCode ? null : Locale(code),
                );
              },
            ),
          ),
          const Divider(height: 32),
          _SectionHeader(
            title: l10n.themeSection,
            icon: Icons.palette_outlined,
          ),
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
          _SectionHeader(title: l10n.scanSection, icon: Icons.nfc_outlined),
          SwitchListTile(
            key: const ValueKey<String>('scan-feedback-switch'),
            title: Text(l10n.scanFeedbackTitle),
            subtitle: Text(l10n.scanFeedbackNote),
            value: settings.scanFeedbackEnabled,
            onChanged: settings.setScanFeedbackEnabled,
          ),
          if (kHapticsDiagnostics)
            ListTile(
              key: const ValueKey<String>('haptics-diagnostics'),
              leading: const Icon(Icons.vibration),
              title: Text(l10n.hapticsDiagnosticsTitle),
              subtitle: Text(l10n.hapticsDiagnosticsNote),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const HapticsDiagnosticsPage(),
                ),
              ),
            ),
          const Divider(height: 32),
          _SectionHeader(
            title: l10n.photoStorageSection,
            icon: Icons.photo_library_outlined,
          ),
          _ChoiceTile(
            title: l10n.photoStorageDatabase,
            selected: settings.photoStorage == PhotoStorageMode.database,
            onTap: () =>
                _selectPhotoStorage(context, PhotoStorageMode.database),
          ),
          _ChoiceTile(
            title: l10n.photoStorageFileSystem,
            selected: settings.photoStorage == PhotoStorageMode.fileSystem,
            onTap: () =>
                _selectPhotoStorage(context, PhotoStorageMode.fileSystem),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              l10n.photoStorageNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const Divider(height: 32),
          _SectionHeader(
            title: l10n.backupSection,
            icon: Icons.backup_outlined,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: lastExport == null
                ? BackupCard(
                    key: const ValueKey<String>('backup-no-exports'),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.backup_outlined,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(l10n.backupLastExportNone)),
                      ],
                    ),
                  )
                : BackupLastExportCard(
                    key: ValueKey<String>(
                      'backup-last-export-${lastExport.uri ?? lastExport.fileName}-${lastExport.exportedAt.millisecondsSinceEpoch}',
                    ),
                    controller: backup,
                    record: lastExport,
                    current: snapshot,
                    onDetails: () => _openResults(context, lastExport),
                  ),
          ),
          ListTile(
            key: const ValueKey<String>('backup-export'),
            leading: const Icon(Icons.upload_file_outlined),
            title: Text(l10n.backupExportTitle),
            subtitle: Text(
              backup.backupFolder == null
                  ? l10n.backupExportSubtitle
                  : l10n.backupExportToFolder(
                      backupFolderLabel(l10n, backup.backupFolder!),
                    ),
            ),
            onTap: () => _exportBackup(context),
            trailing: PopupMenuButton<String>(
              key: const ValueKey<String>('backup-export-menu'),
              onSelected: (String value) {
                if (value == 'saveAs') {
                  _exportBackup(context, saveAs: true);
                } else if (value == 'journal') {
                  _openJournal(context);
                } else if (value == 'changeFolder') {
                  _chooseBackupFolder(context);
                } else if (value == 'resetFolder') {
                  _resetBackupFolder(context);
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'changeFolder',
                  child: Text(l10n.backupFolderChangeMenu),
                ),
                if (backup.canResetFolder)
                  PopupMenuItem<String>(
                    value: 'resetFolder',
                    child: Text(l10n.backupFolderReset),
                  ),
                const PopupMenuDivider(),
                PopupMenuItem<String>(
                  value: 'saveAs',
                  child: Text(l10n.backupExportSaveAs),
                ),
                if (backup.journal.isNotEmpty)
                  PopupMenuItem<String>(
                    value: 'journal',
                    child: Text(l10n.backupJournalTitle),
                  ),
              ],
            ),
          ),
          ListTile(
            key: const ValueKey<String>('backup-import'),
            leading: const Icon(Icons.file_download_outlined),
            title: Text(l10n.backupImportTitle),
            subtitle: Text(l10n.backupImportSubtitle),
            onTap: () => _importBackup(context),
          ),
          const Divider(height: 16),
          ListTile(
            key: const ValueKey<String>('backup-clear'),
            leading: Icon(
              Icons.delete_forever_outlined,
              color: catalogEmpty ? null : theme.colorScheme.error,
            ),
            title: Text(
              l10n.backupClearTitle,
              style: catalogEmpty
                  ? null
                  : TextStyle(color: theme.colorScheme.error),
            ),
            subtitle: Text(
              catalogEmpty
                  ? l10n.backupClearEmptySubtitle
                  : l10n.backupClearSubtitle,
            ),
            enabled: !catalogEmpty,
            onTap: () => _clearCatalog(context),
          ),
          const Divider(height: 32),
          _SectionHeader(title: l10n.aboutSection, icon: Icons.info_outline),
          ListTile(
            key: const ValueKey<String>('about-app'),
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.appTitle),
            subtitle: Text(
              '${l10n.versionLabel(formatAppVersion())}\n$kCopyrightNotice',
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showLicensePage(
              context: context,
              applicationName: l10n.appTitle,
              applicationVersion: formatAppVersion(),
              applicationLegalese: kCopyrightNotice,
            ),
          ),
          ListTile(
            key: const ValueKey<String>('whats-new'),
            leading: const Icon(Icons.new_releases_outlined),
            title: Text(l10n.whatsNewTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(builder: (_) => const WhatsNewPage()),
            ),
          ),
          ListTile(
            key: const ValueKey<String>('privacy-policy'),
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(l10n.privacyPolicyTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const PrivacyPolicyPage(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Диалог конвертации фото: прогресс, затем краткий отчёт.
class _PhotoConversionDialog extends StatefulWidget {
  const _PhotoConversionDialog({
    required this.converter,
    required this.store,
    required this.target,
  });

  final PhotoConverter converter;
  final CatalogStore store;
  final PhotoStorageMode target;

  @override
  State<_PhotoConversionDialog> createState() => _PhotoConversionDialogState();
}

class _PhotoConversionDialogState extends State<_PhotoConversionDialog> {
  int _done = 0;
  int _total = 0;
  PhotoConversionResult? _result;

  @override
  void initState() {
    super.initState();
    _total = widget.converter.countToConvert(widget.store, widget.target);
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    final PhotoConversionResult result = await widget.converter.convert(
      widget.store,
      widget.target,
      onProgress: (PhotoConversionProgress progress) {
        if (!mounted) {
          return;
        }
        setState(() {
          _done = progress.done;
          _total = progress.total;
        });
      },
    );
    if (!mounted) {
      return;
    }
    setState(() => _result = result);
  }

  static String _errorReason(
    AppLocalizations l10n,
    PhotoConversionErrorKind kind,
  ) {
    return switch (kind) {
      PhotoConversionErrorKind.fileMissing => l10n.photoConversionErrorMissing,
      PhotoConversionErrorKind.encodeFailed => l10n.photoConversionErrorEncode,
      PhotoConversionErrorKind.writeFailed => l10n.photoConversionErrorWrite,
      PhotoConversionErrorKind.other => l10n.photoConversionErrorOther,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final PhotoConversionResult? result = _result;

    return PopScope(
      canPop: result != null,
      child: AlertDialog(
        title: Text(l10n.photoConversionTitle),
        content: SizedBox(
          width: 360,
          child: result == null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    LinearProgressIndicator(
                      value: _total <= 0 ? 0 : _done / _total,
                    ),
                    const SizedBox(height: 12),
                    Text(l10n.photoConversionProgress(_done, _total)),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.photoConversionSummary(
                        result.converted,
                        result.total,
                        result.failed,
                      ),
                    ),
                    if (result.saveError != null) ...<Widget>[
                      const SizedBox(height: 8),
                      Text(
                        l10n.photoConversionSaveError,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                    if (result.errors.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 220),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              for (final PhotoConversionError error
                                  in result.errors)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    l10n.photoConversionErrorItem(
                                      error.entityName,
                                      _errorReason(l10n, error.kind),
                                    ),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        actions: <Widget>[
          if (result != null)
            TextButton(
              onPressed: () => Navigator.of(context).pop(result),
              child: Text(l10n.close),
            ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: SectionHeader(icon: icon, title: title),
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
