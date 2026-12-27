import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/backup/backup_files.dart';
import '../../data/backup/backup_format.dart';
import '../../data/backup/backup_store.dart';
import '../../data/db/catalog_persistence.dart';
import '../../l10n/app_localizations.dart';
import 'backup_controller.dart';
import 'backup_formatting.dart';

/// Текст ошибки резервной копии.
String backupErrorText(AppLocalizations l10n, BackupErrorKind kind) {
  return switch (kind) {
    BackupErrorKind.damagedArchive => l10n.backupErrorDamaged,
    BackupErrorKind.unsupportedVersion => l10n.backupErrorUnsupported,
    BackupErrorKind.invalidData => l10n.backupErrorInvalid,
    BackupErrorKind.wrongExtension => l10n.backupErrorWrongExtension,
    BackupErrorKind.markerMissing => l10n.backupErrorMarkerMissing,
    BackupErrorKind.photoMissing => l10n.backupErrorPhotoMissing,
    BackupErrorKind.photoEncode => l10n.backupErrorPhotoEncode,
    BackupErrorKind.readFailed => l10n.backupErrorRead,
    BackupErrorKind.writeFailed => l10n.backupErrorWrite,
    BackupErrorKind.saveCancelled => l10n.backupErrorSaveCancelled,
    BackupErrorKind.saveFailed => l10n.backupErrorSaveFailed,
    BackupErrorKind.folderUnavailable => l10n.backupErrorFolderUnavailable,
    BackupErrorKind.fileMissing => l10n.backupErrorFileMissing,
    BackupErrorKind.unknown => l10n.backupErrorUnknown,
  };
}

Future<void> showBackupErrorDialog(
  BuildContext context, {
  required String title,
  required BackupErrorKind kind,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      final AppLocalizations l10n = AppLocalizations.of(dialogContext);
      return AlertDialog(
        title: Text(title),
        content: Text(backupErrorText(l10n, kind)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.close),
          ),
        ],
      );
    },
  );
}

/// Показывает модальный индикатор на время [task] и закрывает его в конце.
Future<T?> runBackupTaskWithProgress<T>(
  BuildContext context,
  String message,
  Future<T> Function() task,
) async {
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: <Widget>[
                const CircularProgressIndicator(),
                const SizedBox(width: 16),
                Expanded(child: Text(message)),
              ],
            ),
          ),
        );
      },
    ),
  );
  try {
    return await task();
  } finally {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}

/// Строка «подпись — значение» в карточке сведений.
class BackupInfoRow extends StatelessWidget {
  const BackupInfoRow({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// Жёлтое предупреждение под карточкой.
class BackupWarningBanner extends StatelessWidget {
  const BackupWarningBanner({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: theme.colorScheme.onTertiaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onTertiaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Сетка «число — подпись» для содержимого архива.
class BackupCountGrid extends StatelessWidget {
  const BackupCountGrid({super.key, required this.record});

  final ExportRecord record;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final List<({int count, String label})> cells = <({int count, String label})>[
      (
        count: record.anchorCount,
        label: l10n.backupAnchorsLabel(record.anchorCount),
      ),
      (
        count: record.boxCount,
        label: l10n.backupBoxesLabel(record.boxCount),
      ),
      (
        count: record.itemCount,
        label: l10n.backupItemsLabel(record.itemCount),
      ),
      (
        count: record.photoCount,
        label: l10n.backupPhotosLabel(record.photoCount),
      ),
    ];
    final int? tagCount = record.tagCount;
    if (tagCount != null) {
      cells.add((count: tagCount, label: l10n.backupTagsLabel(tagCount)));
    }
    final int? nfcCount = record.nfcCount;
    if (nfcCount != null) {
      cells.add((count: nfcCount, label: l10n.backupNfcLabel(nfcCount)));
    }
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.4,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: <Widget>[
        for (final ({int count, String label}) cell in cells)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${cell.count}',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                cell.label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Карточка с рамкой и внутренними отступами.
class BackupCard extends StatelessWidget {
  const BackupCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}

/// Карточка последнего экспорта в настройках.
class BackupLastExportCard extends StatefulWidget {
  const BackupLastExportCard({
    super.key,
    required this.controller,
    required this.record,
    required this.current,
    required this.onDetails,
  });

  final BackupController controller;
  final ExportRecord record;
  final CatalogData current;
  final VoidCallback onDetails;

  @override
  State<BackupLastExportCard> createState() => _BackupLastExportCardState();
}

class _BackupLastExportCardState extends State<BackupLastExportCard> {
  late Future<BackupFileEntry?> _fileFuture;

  @override
  void initState() {
    super.initState();
    _fileFuture = widget.controller.resolveExportEntry(widget.record);
  }

  @override
  void didUpdateWidget(BackupLastExportCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.record.uri != widget.record.uri ||
        oldWidget.record.fileName != widget.record.fileName ||
        oldWidget.record.exportedAt != widget.record.exportedAt) {
      _fileFuture = widget.controller.resolveExportEntry(widget.record);
    }
  }

  Future<void> _share(BuildContext context) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      await widget.controller.shareExport(widget.record);
    } on BackupException catch (error) {
      if (context.mounted) {
        await showBackupErrorDialog(
          context,
          title: l10n.backupLastExportTitle,
          kind: error.kind,
        );
      }
    } on Object {
      if (context.mounted) {
        await showBackupErrorDialog(
          context,
          title: l10n.backupLastExportTitle,
          kind: BackupErrorKind.unknown,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ExportRecord record = widget.record;
    final String date = formatBackupDate(
      context,
      record.exportedAt,
      withYear: false,
    );
    final String? relative = formatBackupRelativeTime(
      context,
      record.exportedAt,
    );
    final String dateLine = relative == null ? date : '$date · $relative';
    final String location = backupRecordLocation(l10n, record);
    final String? stale = backupSinceChangedLabel(
      context,
      record,
      widget.current.items.length,
    );
    return FutureBuilder<BackupFileEntry?>(
      future: _fileFuture,
      builder: (
        BuildContext context,
        AsyncSnapshot<BackupFileEntry?> snapshot,
      ) {
        final bool checking =
            snapshot.connectionState != ConnectionState.done;
        final BackupFileEntry? entry = snapshot.data;
        final bool exists = !checking && entry != null;
        final String? size = formatBackupFileSize(
          context,
          l10n,
          record.fileSize ?? entry?.size,
        );
        final String meta = size == null ? location : '$location · $size';
        return BackupCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: exists || checking
                        ? theme.colorScheme.primaryContainer
                        : theme.colorScheme.errorContainer,
                    foregroundColor: exists || checking
                        ? theme.colorScheme.onPrimaryContainer
                        : theme.colorScheme.onErrorContainer,
                    child: checking
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            exists
                                ? Icons.check_rounded
                                : Icons.warning_amber_rounded,
                            size: 22,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.backupLastExportTitle,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateLine,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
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
              if (record.skippedPhotos > 0) ...<Widget>[
                const SizedBox(height: 10),
                BackupWarningBanner(
                  text: l10n.backupSkippedPhotosWarning(
                    record.skippedPhotos,
                  ),
                ),
              ],
              if (!checking && !exists) ...<Widget>[
                const SizedBox(height: 10),
                BackupWarningBanner(text: l10n.backupErrorFileMissing),
              ],
              if (stale != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(stale, style: theme.textTheme.bodySmall),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  TextButton(
                    key: const ValueKey<String>('backup-last-export-details'),
                    onPressed: widget.onDetails,
                    child: Text(l10n.backupDetails),
                  ),
                  const SizedBox(width: 4),
                  TextButton(
                    key: const ValueKey<String>('backup-last-export-share'),
                    onPressed: exists ? () => _share(context) : null,
                    child: Text(l10n.backupShare),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
