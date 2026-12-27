import 'package:material_ui/material_ui.dart';

import '../../core/base_screen.dart';
import '../../data/backup/backup_files.dart';
import '../../data/backup/backup_format.dart';
import '../../data/backup/backup_store.dart';
import '../../l10n/app_localizations.dart';
import 'backup_controller.dart';
import 'backup_formatting.dart';
import 'backup_widgets.dart';

typedef BackupImportHandler =
    Future<void> Function(BuildContext context, BackupFileEntry entry);

/// Экран результатов одного экспорта.
class BackupExportResultsScreen extends StatelessWidget {
  const BackupExportResultsScreen({
    super.key,
    required this.controller,
    required this.record,
    this.folderFallback = false,
    this.onImport,
  });

  final BackupController controller;
  final ExportRecord record;
  final bool folderFallback;
  final BackupImportHandler? onImport;

  Future<void> _share(BuildContext context) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      await controller.shareExport(record);
    } on BackupException catch (error) {
      if (!context.mounted) {
        return;
      }
      await showBackupErrorDialog(
        context,
        title: l10n.backupExportResultTitle,
        kind: error.kind,
      );
    } on Object {
      if (!context.mounted) {
        return;
      }
      await showBackupErrorDialog(
        context,
        title: l10n.backupExportResultTitle,
        kind: BackupErrorKind.unknown,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return BaseScreen(
      nfcActive: false,
      title: Text(l10n.backupExportResultTitle),
      body: FutureBuilder<BackupFileEntry?>(
        future: controller.resolveExportEntry(record),
        builder: (
          BuildContext context,
          AsyncSnapshot<BackupFileEntry?> snapshot,
        ) {
          final bool loading =
              snapshot.connectionState != ConnectionState.done;
          final BackupFileEntry? entry = snapshot.data;
          final bool fileExists = !loading && entry != null;
          final String? size = formatBackupFileSize(
            context,
            l10n,
            record.fileSize,
          );
          final String? version = backupVersionValue(l10n, record);
          return ListView(
            key: const ValueKey<String>('backup-results'),
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              const SizedBox(height: 8),
              Center(
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  foregroundColor: theme.colorScheme.onPrimaryContainer,
                  child: Icon(
                    fileExists || loading
                        ? Icons.check_rounded
                        : Icons.warning_amber_rounded,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  l10n.backupResultsDone,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  formatBackupDate(context, record.exportedAt),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (folderFallback) ...<Widget>[
                const SizedBox(height: 12),
                BackupWarningBanner(
                  text: l10n.backupFolderFallbackNotice,
                ),
              ],
              if (!loading && !fileExists) ...<Widget>[
                const SizedBox(height: 12),
                BackupWarningBanner(text: l10n.backupErrorFileMissing),
              ],
              const SizedBox(height: 16),
              BackupCard(
                child: Column(
                  children: <Widget>[
                    BackupInfoRow(
                      label: l10n.backupFileField,
                      value: record.fileName,
                    ),
                    BackupInfoRow(
                      label: l10n.backupLocationField,
                      value: backupRecordLocation(l10n, record),
                    ),
                    if (size != null)
                      BackupInfoRow(
                        label: l10n.backupSizeField,
                        value: size,
                      ),
                    if (version != null)
                      BackupInfoRow(
                        label: l10n.backupVersionField,
                        value: version,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              BackupCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.backupWhatsIncluded,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 12),
                    BackupCountGrid(record: record),
                  ],
                ),
              ),
              if (record.skippedPhotos > 0) ...<Widget>[
                const SizedBox(height: 12),
                BackupWarningBanner(
                  text: l10n.backupSkippedPhotosWarning(record.skippedPhotos),
                ),
              ],
              if (onImport != null) ...<Widget>[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey<String>('backup-results-import'),
                    onPressed: fileExists
                        ? () => onImport!(context, entry)
                        : null,
                    child: Text(l10n.backupImportFromThisFile),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey<String>('backup-results-share'),
                      onPressed: fileExists ? () => _share(context) : null,
                      icon: const Icon(Icons.share_outlined),
                      label: Text(l10n.backupShare),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey<String>('backup-results-done'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.close),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                l10n.backupPrivacyNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const ValueKey<String>('backup-results-journal'),
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => BackupJournalScreen(
                        controller: controller,
                        onImport: onImport,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.history),
                  label: Text(l10n.backupJournalOpen),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Экран всего журнала экспортов (последние 20 успешных записей).
class BackupJournalScreen extends StatelessWidget {
  const BackupJournalScreen({
    super.key,
    required this.controller,
    this.onImport,
  });

  final BackupController controller;
  final BackupImportHandler? onImport;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final List<ExportRecord> entries = controller.journal;
    return BaseScreen(
      nfcActive: false,
      title: Text(l10n.backupJournalTitle),
      body: entries.isEmpty
          ? Center(child: Text(l10n.backupJournalEmpty))
          : ListView.separated(
              key: const ValueKey<String>('backup-journal'),
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (BuildContext context, int index) {
                final ExportRecord entry = entries[index];
                final String? size = formatBackupFileSize(
                  context,
                  l10n,
                  entry.fileSize,
                );
                final String firstLine = formatBackupDate(
                  context,
                  entry.exportedAt,
                );
                final String subtitle =
                    size == null ? firstLine : '$firstLine · $size';
                return ListTile(
                  key: ValueKey<String>(
                    'backup-journal-entry-${entry.exportedAt.millisecondsSinceEpoch}-${entry.fileName}',
                  ),
                  leading: Icon(
                    Icons.insert_drive_file_outlined,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  title: Text(entry.fileName),
                  subtitle: Text(subtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => BackupExportResultsScreen(
                        controller: controller,
                        record: entry,
                        onImport: onImport,
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
