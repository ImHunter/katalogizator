import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/settings/settings_storage.dart';
import '../../data/backup/backup_files.dart';
import '../../data/backup/backup_format.dart';
import '../../data/backup/backup_save_info.dart';
import '../../data/backup/backup_service.dart';
import '../../data/backup/backup_store.dart';
import '../../data/catalog_store.dart';

/// Итог экспорта для интерфейса: куда сохранён файл и что в него вошло.
class BackupExportResult {
  const BackupExportResult({
    required this.saved,
    required this.anchorCount,
    required this.boxCount,
    required this.itemCount,
    required this.photoCount,
    required this.skippedPhotos,
  });

  final SavedBackupFile saved;
  final int anchorCount;
  final int boxCount;
  final int itemCount;
  final int photoCount;

  /// Сколько фото не удалось включить в архив (файл недоступен).
  final int skippedPhotos;
}

/// Действия резервной копии: сборка архива, сохранение, выбор файла и импорт.
///
/// Платформенные плагины подключаются снаружи (в `main.dart`), поэтому класс
/// проверяется тестами без нативных каналов.
class BackupController extends ChangeNotifier {
  BackupController({
    required this.service,
    required this.store,
    required this.files,
    required this.backupStore,
    Future<Directory> Function()? temporaryDirectory,
    DateTime Function()? now,
  }) : _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory,
       _now = now ?? DateTime.now;

  final CatalogBackupService service;
  final CatalogStore store;
  final BackupFileGateway files;
  final BackupStore backupStore;
  final Future<Directory> Function() _temporaryDirectory;
  final DateTime Function() _now;

  BackupFolder? _backupFolder;
  List<ExportRecord> _journal = const <ExportRecord>[];
  String? _pendingImportPath;

  /// Папка, в которую сохраняются резервные копии.
  BackupFolder? get backupFolder => _backupFolder;

  /// Журнал успешных экспортов, новые записи первыми.
  List<ExportRecord> get journal => List<ExportRecord>.unmodifiable(_journal);

  /// Последний успешный экспорт; `null`, если экспортов ещё не было.
  ExportRecord? get lastExport => _journal.isEmpty ? null : _journal.first;

  /// Читает сохранённую папку и журнал экспортов. Вызывается до `runApp`.
  Future<void> load() async {
    _backupFolder = await backupStore.loadFolder();
    _journal = await backupStore.loadJournal();
    notifyListeners();
  }

  /// Просит пользователя выбрать папку и запоминает её.
  ///
  /// `false` — выбор отменён.
  Future<bool> pickBackupFolder() async {
    final BackupFolder? folder = await files.pickFolder();
    if (folder == null) {
      return false;
    }
    await _setBackupFolder(folder);
    return true;
  }

  Future<void> _setBackupFolder(BackupFolder? folder) async {
    _backupFolder = folder;
    notifyListeners();
    try {
      await backupStore.saveFolder(folder);
    } on Object catch (error) {
      debugPrint('Не удалось сохранить папку резервных копий: $error');
    }
  }

  /// Собирает архив, сохраняет его и возвращает итог.
  ///
  /// [saveAs] — открыть системный диалог «Сохранить как» вместо сохранения в
  /// выбранную папку.
  Future<BackupExportResult> export({
    bool saveAs = false,
    void Function(BackupExportProgress progress)? onProgress,
  }) async {
    final Directory temp = await _temporaryDirectory();
    final Directory dir = Directory('${temp.path}/entresol-backup');
    try {
      dir.createSync(recursive: true);
      for (final FileSystemEntity entity in dir.listSync()) {
        if (entity is File) {
          entity.deleteSync();
        }
      }
    } on Object catch (error) {
      throw BackupException(
        BackupErrorKind.writeFailed,
        details: error.toString(),
      );
    }
    final String fileName = backupFileName(_now());
    final String targetPath = '${dir.path}/$fileName';
    try {
      final BackupArchive archive = await service.export(
        store.snapshot(),
        targetPath,
        onProgress: onProgress,
        loadBytes: store.photoBytes,
      );
      final SavedBackupFile saved;
      try {
        saved = await _saveArchive(
          targetPath,
          fileName,
          saveAs: saveAs,
        );
      } on BackupException {
        rethrow;
      } on Object catch (error) {
        throw BackupException(
          BackupErrorKind.saveFailed,
          details: error.toString(),
        );
      }
      final BackupExportResult result = BackupExportResult(
        saved: saved,
        anchorCount: archive.anchorCount,
        boxCount: archive.boxCount,
        itemCount: archive.itemCount,
        photoCount: archive.photoCount,
        skippedPhotos: archive.skippedPhotos,
      );
      await _recordExport(result);
      return result;
    } finally {
      try {
        final File file = File(targetPath);
        if (file.existsSync()) {
          file.deleteSync();
        }
      } on Object {
        // Временный файл не нужен после сохранения или отмены.
      }
    }
  }

  Future<SavedBackupFile> _saveArchive(
    String archivePath,
    String fileName, {
    required bool saveAs,
  }) async {
    if (saveAs) {
      final SavedBackupFile? saved = await files.saveArchiveAs(
        archivePath,
        fileName,
      );
      if (saved == null) {
        throw const BackupException(BackupErrorKind.saveCancelled);
      }
      return saved;
    }
    BackupFolder? folder = _backupFolder;
    if (folder == null) {
      folder = await files.pickFolder();
      if (folder == null) {
        throw const BackupException(BackupErrorKind.saveCancelled);
      }
      await _setBackupFolder(folder);
    }
    try {
      final SavedBackupFile? saved = await files.saveArchiveToFolder(
        archivePath,
        fileName,
        folder,
      );
      if (saved == null) {
        throw const BackupException(BackupErrorKind.saveCancelled);
      }
      return saved;
    } on BackupException catch (error) {
      if (error.kind == BackupErrorKind.folderUnavailable) {
        // Папку могли удалить или отозвать доступ. В следующий раз попросим
        // выбрать её заново.
        await _setBackupFolder(null);
      }
      rethrow;
    }
  }

  Future<void> _recordExport(BackupExportResult result) async {
    final ExportRecord record = ExportRecord(
      exportedAt: _now(),
      fileName: result.saved.fileName,
      locationKind: result.saved.locationKind,
      folder: result.saved.folder,
      providerName: result.saved.providerName,
      anchorCount: result.anchorCount,
      boxCount: result.boxCount,
      itemCount: result.itemCount,
      photoCount: result.photoCount,
      skippedPhotos: result.skippedPhotos,
    );
    final List<ExportRecord> next = <ExportRecord>[
      record,
      ..._journal,
    ];
    _journal = next.length > BackupStore.maxJournalEntries
        ? next.sublist(0, BackupStore.maxJournalEntries)
        : next;
    notifyListeners();
    try {
      await backupStore.saveJournal(_journal);
    } on Object catch (error) {
      // Файл уже сохранён; сбой журнала не должен превращать экспорт в ошибку.
      debugPrint('Не удалось сохранить журнал экспорта: $error');
    }
  }

  /// Файлы `.asl` в папке [folder], новые сверху.
  Future<List<BackupFileEntry>> listArchives(BackupFolder folder) async {
    final List<BackupFileEntry> entries = await files.listArchives(folder);
    final List<BackupFileEntry> filtered = <BackupFileEntry>[
      for (final BackupFileEntry entry in entries)
        if (hasBackupFileExtension(entry.name)) entry,
    ];
    filtered.sort((BackupFileEntry a, BackupFileEntry b) {
      final DateTime aTime =
          a.modifiedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final DateTime bTime =
          b.modifiedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });
    return filtered;
  }

  /// Выбор другой папки только для импорта; настройка экспорта не меняется.
  Future<BackupFolder?> pickFolderForImport() => files.pickFolder();

  /// Копирует выбранный файл и проверяет его перед подтверждением импорта.
  Future<BackupCatalog> inspectArchive(BackupFileEntry entry) async {
    if (!hasBackupFileExtension(entry.name)) {
      throw const BackupException(BackupErrorKind.wrongExtension);
    }
    await discardPendingImport();
    final String path = await files.openArchive(entry);
    _pendingImportPath = path;
    if (!hasBackupFileExtension(path)) {
      await discardPendingImport();
      throw const BackupException(BackupErrorKind.wrongExtension);
    }
    try {
      return await service.inspect(path);
    } on Object {
      await discardPendingImport();
      rethrow;
    }
  }

  /// Удаляет временную копию выбранного файла, если импорт не состоялся.
  Future<void> discardPendingImport() async {
    final String? path = _pendingImportPath;
    if (path == null) {
      return;
    }
    _pendingImportPath = null;
    try {
      final File file = File(path);
      if (file.existsSync()) {
        file.deleteSync();
      }
    } on Object {
      // Временная копия в кэше; её удалит следующий импорт или система.
    }
  }

  /// Применяет проверенную копию к каталогу.
  Future<BackupImportResult> applyImport(
    BackupCatalog catalog, {
    required PhotoStorageMode mode,
    void Function(BackupImportProgress progress)? onProgress,
  }) async {
    try {
      return await service.importCatalog(
        store,
        catalog,
        mode: mode,
        onProgress: onProgress,
      );
    } finally {
      if (catalog.archivePath == _pendingImportPath) {
        await discardPendingImport();
      }
    }
  }
}
