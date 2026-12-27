import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_settings.dart';
import '../../core/base_screen.dart';
import '../../core/settings/settings_storage.dart';
import '../../data/backup/backup_files.dart';
import '../../data/backup/backup_format.dart';
import '../../data/backup/backup_service.dart';
import '../../data/backup/backup_store.dart';
import '../../data/db/catalog_persistence.dart';
import '../../l10n/app_localizations.dart';
import 'backup_controller.dart';
import 'backup_export_screens.dart';
import 'backup_formatting.dart';
import 'backup_ui.dart';
import 'backup_widgets.dart';

/// Проверяет архив и открывает подтверждение импорта.
Future<void> importBackupEntry(
  BuildContext context,
  BackupController controller,
  BackupFileEntry entry,
) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final BackupCatalog? catalog;
  try {
    catalog = await runBackupTaskWithProgress<BackupCatalog>(
      context,
      l10n.backupImportInspecting,
      () => controller.inspectArchive(entry),
    );
  } on BackupException catch (error) {
    if (context.mounted) {
      await showBackupErrorDialog(
        context,
        title: l10n.backupImportFailedTitle,
        kind: error.kind,
      );
    }
    return;
  } on Object {
    if (context.mounted) {
      await showBackupErrorDialog(
        context,
        title: l10n.backupImportFailedTitle,
        kind: BackupErrorKind.unknown,
      );
    }
    return;
  }
  if (catalog == null || !context.mounted) {
    return;
  }
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => BackupImportConfirmationScreen(
        controller: controller,
        catalog: catalog!,
      ),
    ),
  );
  await controller.discardPendingImport();
}

/// Экран выбора источника импорта: последний экспорт, другой файл, недавние.
class BackupImportSourceScreen extends StatefulWidget {
  const BackupImportSourceScreen({super.key, required this.controller});

  final BackupController controller;

  @override
  State<BackupImportSourceScreen> createState() =>
      _BackupImportSourceScreenState();
}

class _BackupImportSourceScreenState extends State<BackupImportSourceScreen> {
  bool _loading = true;
  ExportRecord? _lastRecord;
  BackupFileEntry? _lastEntry;
  List<BackupFileEntry> _recent = const <BackupFileEntry>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ExportRecord? last = widget.controller.lastExport;
    BackupFileEntry? lastEntry;
    if (last != null) {
      try {
        lastEntry = await widget.controller.resolveExportEntry(last);
      } on Object {
        lastEntry = null;
      }
    }
    List<BackupFileEntry> recent = const <BackupFileEntry>[];
    try {
      recent = await widget.controller.listBackupFiles();
    } on Object {
      recent = const <BackupFileEntry>[];
    }
    final String? lastName = last?.fileName;
    recent = recent
        .where(
          (BackupFileEntry entry) =>
              entry.uri != lastEntry?.uri &&
              (lastName == null || entry.name != lastName),
        )
        .toList(growable: false);
    if (!mounted) {
      return;
    }
    setState(() {
      _lastRecord = last;
      _lastEntry = lastEntry;
      _recent = recent;
      _loading = false;
    });
  }

  Future<void> _importEntry(BackupFileEntry entry) async {
    await importBackupEntry(context, widget.controller, entry);
    if (mounted) {
      await _load();
    }
  }

  Future<void> _pickOtherFile() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final BackupFileEntry? entry;
    try {
      entry = await widget.controller.pickArchiveFile();
    } on BackupException catch (error) {
      if (mounted) {
        await showBackupErrorDialog(
          context,
          title: l10n.backupImportFailedTitle,
          kind: error.kind,
        );
      }
      return;
    } on Object {
      if (mounted) {
        await showBackupErrorDialog(
          context,
          title: l10n.backupImportFailedTitle,
          kind: BackupErrorKind.unknown,
        );
      }
      return;
    }
    if (entry == null || !mounted) {
      return;
    }
    await _importEntry(entry);
  }

  void _openResults(ExportRecord record) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BackupExportResultsScreen(
          controller: widget.controller,
          record: record,
          onImport: (BuildContext context, BackupFileEntry entry) async {
            await importBackupEntry(context, widget.controller, entry);
            if (mounted) {
              await _load();
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return BaseScreen(
      nfcActive: false,
      title: Text(l10n.backupImportTitle),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              key: const ValueKey<String>('backup-import-source'),
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Text(
                  l10n.backupImportSourcePrompt,
                  style: theme.textTheme.bodyLarge,
                ),
                if (_lastRecord != null && _lastEntry != null) ...<Widget>[
                  const SizedBox(height: 16),
                  _lastExportCard(context, _lastRecord!, _lastEntry!),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          l10n.backupOr,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                ListTile(
                  key: const ValueKey<String>('backup-import-other-file'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.folder_open_outlined),
                  title: Text(l10n.backupImportOtherFile),
                  subtitle: Text(l10n.backupImportOtherFileSubtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _pickOtherFile,
                ),
                if (_recent.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 16),
                  Text(
                    l10n.backupRecentCopies,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final BackupFileEntry entry in _recent)
                    _recentTile(context, entry),
                ],
              ],
            ),
    );
  }

  Widget _lastExportCard(
    BuildContext context,
    ExportRecord record,
    BackupFileEntry entry,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final String date = formatBackupDate(
      context,
      record.exportedAt,
      withYear: false,
    );
    final String? size = formatBackupFileSize(
      context,
      l10n,
      record.fileSize ?? entry.size,
    );
    final String location = backupRecordLocation(l10n, record);
    final List<String> metaParts = <String>[date];
    if (size != null) {
      metaParts.add(size);
    }
    metaParts.add(location);
    final String meta = metaParts.join(' · ');
    return BackupCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.backupLastExportTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.backupFileFound,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(record.fileName, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 2),
          Text(
            meta,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            backupRecordSummary(l10n, record),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const ValueKey<String>('backup-import-from-last'),
              onPressed: () => _importEntry(entry),
              child: Text(l10n.backupImportFromThisFile),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              key: const ValueKey<String>('backup-import-results'),
              onPressed: () => _openResults(record),
              child: Text(l10n.backupExportResultTitle),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recentTile(BuildContext context, BackupFileEntry entry) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final List<String> parts = <String>[];
    final DateTime? modifiedAt = entry.modifiedAt;
    if (modifiedAt != null) {
      parts.add(formatBackupDate(context, modifiedAt, withYear: false));
    }
    final String? size = formatBackupFileSize(context, l10n, entry.size);
    if (size != null) {
      parts.add(size);
    }
    return ListTile(
      key: ValueKey<String>('backup-import-recent-${entry.name}'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        Icons.insert_drive_file_outlined,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      title: Text(entry.name),
      subtitle: parts.isEmpty ? null : Text(parts.join(' · ')),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _importEntry(entry),
    );
  }
}

/// Экран подтверждения импорта и его выполнения.
class BackupImportConfirmationScreen extends StatefulWidget {
  const BackupImportConfirmationScreen({
    super.key,
    required this.controller,
    required this.catalog,
  });

  final BackupController controller;
  final BackupCatalog catalog;

  @override
  State<BackupImportConfirmationScreen> createState() =>
      _BackupImportConfirmationScreenState();
}

class _BackupImportConfirmationScreenState
    extends State<BackupImportConfirmationScreen> {
  bool _safetyCopy = false;
  bool _importing = false;
  int _done = 0;
  int _total = 0;
  BackupImportResult? _result;
  BackupErrorKind? _error;

  Future<void> _runImport() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PhotoStorageMode mode = context.read<AppSettings>().photoStorage;
    setState(() {
      _importing = true;
      _done = 0;
      _total = widget.catalog.photoCount;
      _error = null;
    });
    if (_safetyCopy) {
      try {
        if (widget.controller.backupFolder == null) {
          final bool ready = await ensureBackupFolderForExport(
            context,
            widget.controller,
          );
          if (!ready) {
            if (mounted) {
              setState(() => _importing = false);
            }
            return;
          }
        }
        if (!mounted) {
          return;
        }
        await runBackupTaskWithProgress<BackupExportResult>(
          context,
          l10n.backupImportSafetyProgress,
          () => widget.controller.export(),
        );
      } on BackupException catch (error) {
        if (!mounted) {
          return;
        }
        setState(() => _importing = false);
        await showDialog<void>(
          context: context,
          builder: (BuildContext dialogContext) {
            final AppLocalizations dialogL10n =
                AppLocalizations.of(dialogContext);
            return AlertDialog(
              title: Text(dialogL10n.backupImportFailedTitle),
              content: Text(
                '${dialogL10n.backupImportSafetyFailed}\n\n'
                '${backupErrorText(dialogL10n, error.kind)}',
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(dialogL10n.close),
                ),
              ],
            );
          },
        );
        return;
      } on Object {
        if (!mounted) {
          return;
        }
        setState(() => _importing = false);
        await showBackupErrorDialog(
          context,
          title: l10n.backupImportFailedTitle,
          kind: BackupErrorKind.unknown,
        );
        return;
      }
    }
    if (!mounted) {
      return;
    }
    try {
      final BackupImportResult result = await widget.controller.applyImport(
        widget.catalog,
        mode: mode,
        onProgress: (BackupImportProgress progress) {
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
      setState(() {
        _result = result;
        _importing = false;
      });
    } on BackupException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _importing = false;
        _error = error.kind;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _importing = false;
        _error = BackupErrorKind.unknown;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: !_importing,
      child: BaseScreen(
        nfcActive: false,
        title: Text(l10n.backupImportConfirmPageTitle),
        body: _buildBody(context, l10n),
      ),
    );
  }

  Widget _buildBody(BuildContext context, AppLocalizations l10n) {
    final ThemeData theme = Theme.of(context);
    final BackupImportResult? result = _result;
    if (result != null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          BackupCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.backupImportSummary(
                    result.anchorCount,
                    result.boxCount,
                    result.itemCount,
                    result.photoCount,
                  ),
                ),
                if (result.repairs > 0) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    l10n.backupImportRepairs(result.repairs),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey<String>('backup-import-to-catalog'),
            onPressed: () => Navigator.of(
              context,
            ).popUntil((Route<dynamic> route) => route.isFirst),
            child: Text(l10n.backupToCatalog),
          ),
        ],
      );
    }
    final BackupErrorKind? error = _error;
    if (error != null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          BackupWarningBanner(text: backupErrorText(l10n, error)),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.backupBack),
          ),
        ],
      );
    }
    if (_importing) {
      final double value = _total > 0 ? _done / _total : 0;
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            LinearProgressIndicator(value: value),
            const SizedBox(height: 12),
            Text(
              _total > 0
                  ? l10n.backupImportProgress(_done, _total)
                  : l10n.backupImportProcessing,
            ),
          ],
        ),
      );
    }
    final CatalogData current = widget.controller.store.snapshot();
    final BackupCatalog incoming = widget.catalog;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        BackupCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(incoming.archivePath.split(RegExp(r'[\\/]')).last),
              if (incoming.exportedAt != null) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  l10n.backupArchiveCreated(
                    formatBackupDate(context, incoming.exportedAt!),
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _ComparisonTable(
                current: current,
                incoming: incoming,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BackupWarningBanner(text: l10n.backupImportReplaceWarning),
        const SizedBox(height: 8),
        SwitchListTile(
          key: const ValueKey<String>('backup-import-safety'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.backupImportSafety),
          subtitle: Text(l10n.backupImportSafetySubtitle),
          value: _safetyCopy,
          onChanged: _importing
              ? null
              : (bool value) => setState(() => _safetyCopy = value),
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                onPressed: _importing
                    ? null
                    : () => Navigator.of(context).pop(),
                child: Text(l10n.cancel),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const ValueKey<String>('backup-import-start'),
                onPressed: _importing ? null : _runImport,
                child: Text(l10n.backupImportStart),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ComparisonTable extends StatelessWidget {
  const _ComparisonTable({required this.current, required this.incoming});

  final CatalogData current;
  final BackupCatalog incoming;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    Widget row(String label, int now, int inFile) {
      final TextStyle? style = theme.textTheme.bodyMedium;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            Expanded(flex: 2, child: Text(label, style: style)),
            Expanded(
              child: Text(
                '$now',
                textAlign: TextAlign.end,
                style: style,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$inFile',
                textAlign: TextAlign.end,
                style: style,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(flex: 2, child: SizedBox()),
            Expanded(
              child: Text(
                l10n.backupImportTableNow,
                textAlign: TextAlign.end,
                style: theme.textTheme.labelLarge,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.backupImportTableFile,
                textAlign: TextAlign.end,
                style: theme.textTheme.labelLarge,
              ),
            ),
          ],
        ),
        row(
          l10n.backupCategoryAnchors,
          current.anchors.length,
          incoming.anchorCount,
        ),
        row(
          l10n.backupCategoryBoxes,
          current.boxes.length,
          incoming.boxCount,
        ),
        row(
          l10n.backupCategoryItems,
          current.items.length,
          incoming.itemCount,
        ),
        row(
          l10n.backupCategoryPhotos,
          current.photoCount,
          incoming.photoCount,
        ),
      ],
    );
  }
}
