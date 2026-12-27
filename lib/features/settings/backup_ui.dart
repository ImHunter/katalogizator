import 'package:material_ui/material_ui.dart';

import '../../data/backup/backup_format.dart';
import '../../data/backup/backup_service.dart';
import '../../l10n/app_localizations.dart';
import 'backup_controller.dart';
import 'backup_export_screens.dart';
import 'backup_widgets.dart';

/// Просит выбрать папку, если она ещё не настроена.
Future<bool> ensureBackupFolderForExport(
  BuildContext context,
  BackupController controller,
) {
  if (controller.backupFolder != null) {
    return Future<bool>.value(true);
  }
  return chooseBackupFolder(context, controller);
}

/// Выбор папки резервных копий с пояснением при первом выборе.
Future<bool> chooseBackupFolder(
  BuildContext context,
  BackupController controller,
) async {
  if (controller.backupFolder == null) {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppLocalizations l10n = AppLocalizations.of(dialogContext);
        return AlertDialog(
          title: Text(l10n.backupFolderChooseTitle),
          content: Text(l10n.backupFolderChoosePrompt),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.backupFolderChooseAction),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) {
      return false;
    }
  }
  try {
    return await controller.pickBackupFolder();
  } on BackupException catch (error) {
    if (context.mounted) {
      await showBackupErrorDialog(
        context,
        title: AppLocalizations.of(context).backupFolderTitle,
        kind: error.kind,
      );
    }
    return false;
  } on Object {
    if (context.mounted) {
      await showBackupErrorDialog(
        context,
        title: AppLocalizations.of(context).backupFolderTitle,
        kind: BackupErrorKind.unknown,
      );
    }
    return false;
  }
}

/// Экспорт каталога: прогресс, затем экран результатов.
Future<void> runBackupExport(
  BuildContext context,
  BackupController controller, {
  bool saveAs = false,
  BackupImportHandler? onImport,
}) async {
  final BackupExportResult? result = await showDialog<BackupExportResult>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => _BackupExportProgressDialog(
      controller: controller,
      saveAs: saveAs,
    ),
  );
  if (result == null || !context.mounted) {
    return;
  }
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => BackupExportResultsScreen(
        controller: controller,
        record: result.record,
        folderFallback: result.folderFallback,
        onImport: onImport,
      ),
    ),
  );
}

class _BackupExportProgressDialog extends StatefulWidget {
  const _BackupExportProgressDialog({
    required this.controller,
    required this.saveAs,
  });

  final BackupController controller;
  final bool saveAs;

  @override
  State<_BackupExportProgressDialog> createState() =>
      _BackupExportProgressDialogState();
}

class _BackupExportProgressDialogState
    extends State<_BackupExportProgressDialog> {
  int _done = 0;
  int _total = 0;
  BackupErrorKind? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    try {
      final BackupExportResult result = await widget.controller.export(
        saveAs: widget.saveAs,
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
      Navigator.of(context).pop(result);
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
    final BackupErrorKind? error = _error;
    final String title;
    if (error == BackupErrorKind.saveCancelled) {
      title = l10n.backupExportCancelledTitle;
    } else if (error != null) {
      title = l10n.backupExportFailedTitle;
    } else {
      title = l10n.backupExportProgressTitle;
    }
    return PopScope(
      canPop: error != null,
      child: AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 360,
          child: error != null
              ? Text(
                  backupErrorText(l10n, error),
                  style: error == BackupErrorKind.saveCancelled
                      ? theme.textTheme.bodyMedium
                      : theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                )
              : _progress(l10n),
        ),
        actions: <Widget>[
          if (error != null)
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
