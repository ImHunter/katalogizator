import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_settings.dart';
import '../../core/settings/settings_storage.dart';
import '../../data/backup/backup_format.dart';
import '../../data/backup/backup_save_info.dart';
import '../../data/backup/backup_service.dart';
import '../../data/db/catalog_persistence.dart';
import '../../l10n/app_localizations.dart';
import 'backup_controller.dart';

/// Экспорт каталога: прогресс, «Сохранить как» и итог в одном диалоге.
Future<void> runBackupExport(
  BuildContext context,
  BackupController controller,
) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => _BackupExportDialog(controller: controller),
  );
}

/// Импорт каталога: выбор архива, подтверждение, прогресс и отчёт.
Future<void> runBackupImport(
  BuildContext context,
  BackupController controller,
) async {
  final PhotoStorageMode mode = context.read<AppSettings>().photoStorage;
  final BackupCatalog? inspected;
  try {
    inspected = await controller.pickAndInspect();
  } on BackupException catch (error) {
    if (!context.mounted) {
      return;
    }
    await _showImportError(context, error.kind);
    return;
  } on Object {
    if (!context.mounted) {
      return;
    }
    await _showImportError(context, BackupErrorKind.unknown);
    return;
  }
  if (inspected == null || !context.mounted) {
    return;
  }
  final BackupCatalog archive = inspected;
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      final AppLocalizations l10n = AppLocalizations.of(dialogContext);
      final CatalogData current = controller.store.snapshot();
      return AlertDialog(
        title: Text(l10n.backupImportConfirmTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.backupImportConfirmCurrent(
                current.anchors.length,
                current.boxes.length,
                current.items.length,
                current.photoCount,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.backupImportConfirmIncoming(
                archive.anchorCount,
                archive.boxCount,
                archive.itemCount,
                archive.photoCount,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.backupImportConfirmReplace),
          ),
        ],
      );
    },
  );
  if (confirmed != true || !context.mounted) {
    return;
  }
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => _BackupImportDialog(
      controller: controller,
      catalog: archive,
      mode: mode,
    ),
  );
}

String _errorText(AppLocalizations l10n, BackupErrorKind kind) {
  return switch (kind) {
    BackupErrorKind.damagedArchive => l10n.backupErrorDamaged,
    BackupErrorKind.unsupportedVersion => l10n.backupErrorUnsupported,
    BackupErrorKind.invalidData => l10n.backupErrorInvalid,
    BackupErrorKind.wrongExtension => l10n.backupErrorWrongExtension,
    BackupErrorKind.photoMissing => l10n.backupErrorPhotoMissing,
    BackupErrorKind.photoEncode => l10n.backupErrorPhotoEncode,
    BackupErrorKind.readFailed => l10n.backupErrorRead,
    BackupErrorKind.writeFailed => l10n.backupErrorWrite,
    BackupErrorKind.saveCancelled => l10n.backupErrorSaveCancelled,
    BackupErrorKind.saveFailed => l10n.backupErrorSaveFailed,
    BackupErrorKind.unknown => l10n.backupErrorUnknown,
  };
}

/// Понятное описание места, куда пользователь сохранил файл.
String _backupSaveLocation(AppLocalizations l10n, SavedBackupFile saved) {
  String join(String root, String? folder) {
    final String clean = folder?.trim() ?? '';
    return clean.isEmpty ? root : '$root/$clean';
  }

  return switch (saved.locationKind) {
    BackupLocationKind.internalStorage => join(
      l10n.backupLocationInternal,
      saved.folder,
    ),
    BackupLocationKind.sdCard => join(l10n.backupLocationSdCard, saved.folder),
    BackupLocationKind.downloads => join(
      l10n.backupLocationDownloads,
      saved.folder,
    ),
    BackupLocationKind.other =>
      saved.providerName?.trim().isNotEmpty == true
          ? saved.providerName!.trim()
          : l10n.backupLocationChosen,
  };
}

Future<void> _showImportError(BuildContext context, BackupErrorKind kind) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      final AppLocalizations l10n = AppLocalizations.of(dialogContext);
      return AlertDialog(
        title: Text(l10n.backupImportFailedTitle),
        content: Text(_errorText(l10n, kind)),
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

class _BackupExportDialog extends StatefulWidget {
  const _BackupExportDialog({required this.controller});

  final BackupController controller;

  @override
  State<_BackupExportDialog> createState() => _BackupExportDialogState();
}

class _BackupExportDialogState extends State<_BackupExportDialog> {
  int _done = 0;
  int _total = 0;
  BackupExportResult? _result;
  BackupErrorKind? _error;

  bool get _finished => _result != null || _error != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    try {
      final BackupExportResult result = await widget.controller.export(
        onProgress: (BackupExportProgress progress) {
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
    } on BackupException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = error.kind);
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() => _error = BackupErrorKind.unknown);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final BackupExportResult? result = _result;
    final BackupErrorKind? error = _error;
    final String title;
    if (result != null) {
      title = l10n.backupExportResultTitle;
    } else if (error == BackupErrorKind.saveCancelled) {
      title = l10n.backupExportCancelledTitle;
    } else if (error != null) {
      title = l10n.backupExportFailedTitle;
    } else {
      title = l10n.backupExportProgressTitle;
    }
    return PopScope(
      canPop: _finished,
      child: AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 360,
          child: result != null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.backupExportSummary(
                        result.anchorCount,
                        result.boxCount,
                        result.itemCount,
                        result.photoCount,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(l10n.backupExportFile(result.saved.fileName)),
                    const SizedBox(height: 4),
                    Text(
                      l10n.backupExportLocation(
                        _backupSaveLocation(l10n, result.saved),
                      ),
                    ),
                    if (result.skippedPhotos > 0) ...<Widget>[
                      const SizedBox(height: 8),
                      Text(
                        l10n.backupExportSkipped(result.skippedPhotos),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                )
              : error != null
              ? Text(
                  _errorText(l10n, error),
                  style: error == BackupErrorKind.saveCancelled
                      ? theme.textTheme.bodyMedium
                      : theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                )
              : _progress(l10n),
        ),
        actions: <Widget>[
          if (_finished)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.close),
            ),
        ],
      ),
    );
  }

  Widget _progress(AppLocalizations l10n) {
    if (_total <= 0) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const LinearProgressIndicator(),
          const SizedBox(height: 12),
          Text(l10n.backupExportPreparing),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LinearProgressIndicator(value: _done / _total),
        const SizedBox(height: 12),
        Text(l10n.backupExportProgress(_done, _total)),
      ],
    );
  }
}

class _BackupImportDialog extends StatefulWidget {
  const _BackupImportDialog({
    required this.controller,
    required this.catalog,
    required this.mode,
  });

  final BackupController controller;
  final BackupCatalog catalog;
  final PhotoStorageMode mode;

  @override
  State<_BackupImportDialog> createState() => _BackupImportDialogState();
}

class _BackupImportDialogState extends State<_BackupImportDialog> {
  late int _total;
  int _done = 0;
  BackupImportResult? _result;
  BackupErrorKind? _error;

  bool get _finished => _result != null || _error != null;

  @override
  void initState() {
    super.initState();
    _total = widget.catalog.photoCount;
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    try {
      final BackupImportResult result = await widget.controller.applyImport(
        widget.catalog,
        mode: widget.mode,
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
      setState(() => _result = result);
    } on BackupException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = error.kind);
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() => _error = BackupErrorKind.unknown);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final BackupImportResult? result = _result;
    final BackupErrorKind? error = _error;
    return PopScope(
      canPop: _finished,
      child: AlertDialog(
        title: Text(l10n.backupImportTitle),
        content: SizedBox(
          width: 360,
          child: result != null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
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
                )
              : error != null
              ? Text(
                  _errorText(l10n, error),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                )
              : _progress(l10n),
        ),
        actions: <Widget>[
          if (_finished)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.close),
            ),
        ],
      ),
    );
  }

  Widget _progress(AppLocalizations l10n) {
    if (_total <= 0) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const LinearProgressIndicator(),
          const SizedBox(height: 12),
          Text(l10n.backupImportProcessing),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LinearProgressIndicator(value: _done / _total),
        const SizedBox(height: 12),
        Text(l10n.backupImportProgress(_done, _total)),
      ],
    );
  }
}
