import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_settings.dart';
import '../../core/settings/settings_storage.dart';
import '../../data/backup/backup_files.dart';
import '../../data/backup/backup_format.dart';
import '../../data/backup/backup_save_info.dart';
import '../../data/backup/backup_service.dart';
import '../../data/backup/backup_store.dart';
import '../../data/db/catalog_persistence.dart';
import '../../l10n/app_localizations.dart';
import 'backup_controller.dart';

/// Понятное описание места, где лежит резервная копия.
String backupLocationLabel(
  AppLocalizations l10n, {
  required BackupLocationKind kind,
  String? folder,
  String? providerName,
}) {
  String join(String root, String? folder) {
    final String clean = folder?.trim() ?? '';
    return clean.isEmpty ? root : '$root/$clean';
  }

  return switch (kind) {
    BackupLocationKind.internalStorage => join(
      l10n.backupLocationInternal,
      folder,
    ),
    BackupLocationKind.sdCard => join(l10n.backupLocationSdCard, folder),
    BackupLocationKind.downloads => join(
      l10n.backupLocationDownloads,
      folder,
    ),
    BackupLocationKind.other =>
      providerName?.trim().isNotEmpty == true
          ? providerName!.trim()
          : l10n.backupLocationChosen,
  };
}

/// Подпись выбранной папки резервных копий.
String backupFolderLabel(AppLocalizations l10n, BackupFolder folder) {
  return backupLocationLabel(
    l10n,
    kind: folder.locationKind,
    folder: folder.folder,
    providerName: folder.providerName,
  );
}

/// Краткая строка о последнем экспорте для пункта настроек.
String backupLastExportLabel(BuildContext context, ExportRecord record) {
  final AppLocalizations l10n = AppLocalizations.of(context);
  return l10n.backupLastExport(
    _formatDateTime(context, record.exportedAt),
    record.fileName,
  );
}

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
      await _showErrorDialog(
        context,
        AppLocalizations.of(context).backupFolderTitle,
        error.kind,
      );
    }
    return false;
  } on Object {
    if (context.mounted) {
      await _showErrorDialog(
        context,
        AppLocalizations.of(context).backupFolderTitle,
        BackupErrorKind.unknown,
      );
    }
    return false;
  }
}

/// Экспорт каталога: прогресс и итог в одном диалоге.
Future<void> runBackupExport(
  BuildContext context,
  BackupController controller, {
  bool saveAs = false,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => _BackupExportDialog(
      controller: controller,
      saveAs: saveAs,
    ),
  );
}

/// Импорт каталога: выбор файла `.asl` из папки, подтверждение, прогресс и отчёт.
Future<void> runBackupImport(
  BuildContext context,
  BackupController controller,
) async {
  final PhotoStorageMode mode = context.read<AppSettings>().photoStorage;
  final BackupCatalog? inspected;
  try {
    inspected = await showDialog<BackupCatalog>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) =>
          _BackupImportPickerDialog(controller: controller),
    );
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
  if (inspected == null) {
    await controller.discardPendingImport();
    return;
  }
  if (!context.mounted) {
    await controller.discardPendingImport();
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
    await controller.discardPendingImport();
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

String _formatDateTime(BuildContext context, DateTime moment) {
  final Locale locale = Localizations.localeOf(context);
  return DateFormat.yMd(
    locale.toLanguageTag(),
  ).add_Hm().format(moment.toLocal());
}

String _formatFileSize(
  BuildContext context,
  AppLocalizations l10n,
  int bytes,
) {
  final Locale locale = Localizations.localeOf(context);
  final NumberFormat format = NumberFormat('#,##0.#', locale.toLanguageTag());
  if (bytes < 1024) {
    return l10n.backupFileSize('$bytes', l10n.backupSizeBytes);
  }
  final double kb = bytes / 1024;
  if (kb < 1024) {
    return l10n.backupFileSize(format.format(kb), l10n.backupSizeKb);
  }
  final double mb = kb / 1024;
  if (mb < 1024) {
    return l10n.backupFileSize(format.format(mb), l10n.backupSizeMb);
  }
  return l10n.backupFileSize(format.format(mb / 1024), l10n.backupSizeGb);
}

String? _fileEntrySubtitle(
  BuildContext context,
  AppLocalizations l10n,
  BackupFileEntry entry,
) {
  final List<String> parts = <String>[];
  final DateTime? modifiedAt = entry.modifiedAt;
  if (modifiedAt != null) {
    parts.add(_formatDateTime(context, modifiedAt));
  }
  final int? size = entry.size;
  if (size != null) {
    parts.add(_formatFileSize(context, l10n, size));
  }
  return parts.isEmpty ? null : parts.join(' · ');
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
    BackupErrorKind.folderUnavailable => l10n.backupErrorFolderUnavailable,
    BackupErrorKind.unknown => l10n.backupErrorUnknown,
  };
}

Future<void> _showErrorDialog(
  BuildContext context,
  String title,
  BackupErrorKind kind,
) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      final AppLocalizations l10n = AppLocalizations.of(dialogContext);
      return AlertDialog(
        title: Text(title),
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

Future<void> _showImportError(BuildContext context, BackupErrorKind kind) {
  return _showErrorDialog(
    context,
    AppLocalizations.of(context).backupImportFailedTitle,
    kind,
  );
}

class _BackupImportPickerDialog extends StatefulWidget {
  const _BackupImportPickerDialog({required this.controller});

  final BackupController controller;

  @override
  State<_BackupImportPickerDialog> createState() =>
      _BackupImportPickerDialogState();
}

class _BackupImportPickerDialogState extends State<_BackupImportPickerDialog> {
  BackupFolder? _folder;
  List<BackupFileEntry>? _entries;
  BackupErrorKind? _folderError;
  bool _loading = false;
  bool _pickingFolder = false;
  bool _inspecting = false;

  @override
  void initState() {
    super.initState();
    _folder = widget.controller.backupFolder;
    if (_folder != null) {
      _loading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load(_folder!));
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pickFolder());
    }
  }

  Future<void> _pickFolder() async {
    if (_pickingFolder || _inspecting) {
      return;
    }
    setState(() {
      _pickingFolder = true;
      _folderError = null;
    });
    try {
      final BackupFolder? folder = await widget.controller.pickFolderForImport();
      if (!mounted) {
        return;
      }
      setState(() => _pickingFolder = false);
      if (folder != null) {
        await _load(folder);
      }
    } on BackupException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _pickingFolder = false;
        _folderError = error.kind;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _pickingFolder = false;
        _folderError = BackupErrorKind.unknown;
      });
    }
  }

  Future<void> _load(BackupFolder folder) async {
    setState(() {
      _folder = folder;
      _entries = null;
      _folderError = null;
      _loading = true;
    });
    try {
      final List<BackupFileEntry> entries = await widget.controller.listArchives(
        folder,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _entries = entries;
        _loading = false;
      });
    } on BackupException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _folderError = error.kind;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _folderError = BackupErrorKind.unknown;
      });
    }
  }

  Future<void> _inspect(BackupFileEntry entry) async {
    if (_inspecting || _loading || _pickingFolder) {
      return;
    }
    setState(() => _inspecting = true);
    try {
      final BackupCatalog catalog = await widget.controller.inspectArchive(
        entry,
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(catalog);
    } on BackupException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _inspecting = false);
      await _showImportError(context, error.kind);
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() => _inspecting = false);
      await _showImportError(context, BackupErrorKind.unknown);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool busy = _loading || _pickingFolder || _inspecting;
    return PopScope(
      canPop: !_inspecting && !_pickingFolder,
      child: AlertDialog(
        title: Text(l10n.backupImportPickerTitle),
        content: SizedBox(
          width: 360,
          height: 320,
          child: _content(context, l10n),
        ),
        actions: <Widget>[
          TextButton(
            key: const ValueKey<String>('backup-import-cancel'),
            onPressed: (_inspecting || _pickingFolder)
                ? null
                : () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            key: const ValueKey<String>('backup-import-folder'),
            onPressed: busy ? null : _pickFolder,
            child: Text(
              _folder == null
                  ? l10n.backupImportChooseFolder
                  : l10n.backupImportFolderOther,
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, AppLocalizations l10n) {
    if (_pickingFolder) {
      return _busy(l10n.backupImportChoosingFolder);
    }
    if (_inspecting) {
      return _busy(l10n.backupImportInspecting);
    }
    if (_loading) {
      return _busy(l10n.backupImportProcessing);
    }
    final BackupErrorKind? folderError = _folderError;
    if (folderError != null) {
      return _centered(
        folderError == BackupErrorKind.folderUnavailable
            ? l10n.backupErrorFolderUnavailable
            : l10n.backupErrorFolderRead,
      );
    }
    final List<BackupFileEntry>? entries = _entries;
    if (entries == null) {
      return _centered(l10n.backupImportFolderPrompt);
    }
    if (entries.isEmpty) {
      return _centered(l10n.backupImportEmptyFolder);
    }
    final BackupFolder? folder = _folder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (folder != null) ...<Widget>[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              backupFolderLabel(l10n, folder),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const Divider(height: 1),
        ],
        Expanded(
          child: ListView.builder(
            itemCount: entries.length,
            itemBuilder: (BuildContext context, int index) {
              final BackupFileEntry entry = entries[index];
              final String? subtitle = _fileEntrySubtitle(
                context,
                l10n,
                entry,
              );
              return ListTile(
                key: ValueKey<String>('backup-import-file-${entry.name}'),
                leading: const Icon(Icons.insert_drive_file_outlined),
                title: Text(entry.name),
                subtitle: subtitle == null ? null : Text(subtitle),
                onTap: () => _inspect(entry),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _busy(String text) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        Text(text, textAlign: TextAlign.center),
      ],
    );
  }

  Widget _centered(String text) {
    return Center(child: Text(text, textAlign: TextAlign.center));
  }
}

class _BackupExportDialog extends StatefulWidget {
  const _BackupExportDialog({required this.controller, required this.saveAs});

  final BackupController controller;
  final bool saveAs;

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
                        backupLocationLabel(
                          l10n,
                          kind: result.saved.locationKind,
                          folder: result.saved.folder,
                          providerName: result.saved.providerName,
                        ),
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
