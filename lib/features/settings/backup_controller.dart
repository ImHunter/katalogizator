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
import '../../data/db/catalog_persistence.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';

/// Итог экспорта для интерфейса.
class BackupExportResult {
  const BackupExportResult({
    required this.record,
    this.folderFallback = false,
  });

  final ExportRecord record;

  /// Выбранная папка оказалась недоступна и файл ушёл в папку по умолчанию.
  final bool folderFallback;
}

class _SavedArchive {
  const _SavedArchive(this.saved, {this.folderFallback = false});

  final SavedBackupFile saved;
  final bool folderFallback;
}

/// Действия резервной копии: сборка архива, сохранение, импорт и журнал.
///
/// Платформенные плагины подключаются снаружи (в `main.dart`), поэтому класс
/// проверяется тестами без нативных каналов.
class BackupController extends ChangeNotifier {
  BackupController({
    required this.service,
    required this.store,
    required this.files,
    required this.backupStore,
    required this.appVersion,
    Future<Directory> Function()? temporaryDirectory,
    DateTime Function()? now,
  }) : _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory,
       _now = now ?? DateTime.now;

  final CatalogBackupService service;
  final CatalogStore store;
  final BackupFileGateway files;
  final BackupStore backupStore;

  /// Версия приложения для журнала (например, `1.3.0`).
  final String appVersion;

  final Future<Directory> Function() _temporaryDirectory;
  final DateTime Function() _now;

  BackupFolder? _chosenFolder;
  BackupFolder? _defaultFolder;
  List<ExportRecord> _journal = const <ExportRecord>[];
  String? _pendingImportPath;

  /// Папка по умолчанию; `null`, если платформа не умеет писать в неё сама.
  BackupFolder? get defaultFolder => _defaultFolder;

  /// Выбранная вручную папка; `null` — используется папка по умолчанию.
  BackupFolder? get chosenFolder => _chosenFolder;

  /// Фактическая папка экспорта.
  BackupFolder? get backupFolder => _chosenFolder ?? _defaultFolder;

  /// Экспорт идёт в папку по умолчанию.
  bool get usesDefaultFolder => _chosenFolder == null && _defaultFolder != null;

  /// Можно вернуться к папке по умолчанию.
  bool get canResetFolder => _chosenFolder != null && _defaultFolder != null;

  /// Журнал успешных экспортов, новые записи первыми.
  List<ExportRecord> get journal => List<ExportRecord>.unmodifiable(_journal);

  /// Последний успешный экспорт; `null`, если экспортов ещё не было.
  ExportRecord? get lastExport => _journal.isEmpty ? null : _journal.first;

  /// Читает настройки папки, журнал и доступность папки по умолчанию.
  Future<void> load() async {
    _chosenFolder = await backupStore.loadFolder();
    _journal = await backupStore.loadJournal();
    try {
      _defaultFolder = await files.defaultFolder();
    } on Object catch (error) {
      _defaultFolder = null;
      debugPrint('Не удалось определить папку резервных копий: $error');
    }
    notifyListeners();
  }

  /// Просит пользователя выбрать папку вручную и запоминает её.
  Future<bool> pickBackupFolder() async {
    final BackupFolder? folder = await files.pickFolder();
    if (folder == null) {
      return false;
    }
    await _setChosenFolder(folder);
    return true;
  }

  /// Возвращает папку по умолчанию.
  Future<void> resetBackupFolder() => _setChosenFolder(null);

  Future<void> _setChosenFolder(BackupFolder? folder) async {
    _chosenFolder = folder;
    notifyListeners();
    try {
      await backupStore.saveFolder(folder);
    } on Object catch (error) {
      debugPrint('Не удалось сохранить папку резервных копий: $error');
    }
  }

  /// Собирает архив, сохраняет его и возвращает запись журнала.
  ///
  /// [saveAs] — открыть системный диалог «Сохранить как» вместо обычной папки.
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
    final DateTime exportedAt = _now();
    final String fileName = backupFileName(exportedAt);
    final String targetPath = '${dir.path}/$fileName';
    final Stopwatch stopwatch = Stopwatch()..start();
    try {
      final CatalogData data = store.snapshot();
      final BackupArchive archive = await service.export(
        data,
        targetPath,
        onProgress: onProgress,
        loadBytes: store.photoBytes,
      );
      int? fileSize;
      try {
        fileSize = File(targetPath).lengthSync();
      } on Object {
        fileSize = null;
      }
      final _SavedArchive saved;
      try {
        saved = await _saveArchive(targetPath, fileName, saveAs: saveAs);
      } on BackupException {
        rethrow;
      } on Object catch (error) {
        throw BackupException(
          BackupErrorKind.saveFailed,
          details: error.toString(),
        );
      }
      stopwatch.stop();
      final ExportRecord record = ExportRecord(
        exportedAt: exportedAt,
        fileName: saved.saved.fileName,
        locationKind: saved.saved.locationKind,
        folder: saved.saved.folder,
        providerName: saved.saved.providerName,
        anchorCount: archive.anchorCount,
        boxCount: archive.boxCount,
        itemCount: archive.itemCount,
        photoCount: archive.photoCount,
        skippedPhotos: archive.skippedPhotos,
        fileSize: fileSize,
        uri: saved.saved.uri,
        tagCount: data.tags.length,
        nfcCount: _nfcCount(data),
        durationMs: stopwatch.elapsedMilliseconds,
        appVersion: appVersion,
        formatVersion: kBackupFormatVersion,
      );
      await _recordExport(record);
      return BackupExportResult(
        record: record,
        folderFallback: saved.folderFallback,
      );
    } finally {
      stopwatch.stop();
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

  int _nfcCount(CatalogData data) {
    final Set<String> uids = <String>{};
    for (final Anchor anchor in data.anchors) {
      final String? uid = anchor.nfcUid?.trim();
      if (uid != null && uid.isNotEmpty) {
        uids.add(uid);
      }
    }
    for (final Box box in data.boxes) {
      final String? uid = box.nfcUid?.trim();
      if (uid != null && uid.isNotEmpty) {
        uids.add(uid);
      }
    }
    return uids.length;
  }

  Future<_SavedArchive> _saveArchive(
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
      return _SavedArchive(saved);
    }

    final BackupFolder? chosen = _chosenFolder;
    if (chosen != null) {
      try {
        final SavedBackupFile? saved = await files.saveArchiveToFolder(
          archivePath,
          fileName,
          chosen,
        );
        if (saved == null) {
          throw const BackupException(BackupErrorKind.saveCancelled);
        }
        return _SavedArchive(saved);
      } on BackupException catch (error) {
        if (error.kind != BackupErrorKind.folderUnavailable) {
          rethrow;
        }
        await _setChosenFolder(null);
        if (_defaultFolder == null) {
          rethrow;
        }
      }
    }

    final BackupFolder? defaultFolder = _defaultFolder;
    if (defaultFolder != null) {
      final SavedBackupFile? saved = await files.saveArchiveToDefault(
        archivePath,
        fileName,
      );
      if (saved == null) {
        throw const BackupException(BackupErrorKind.saveCancelled);
      }
      return _SavedArchive(saved, folderFallback: chosen != null);
    }

    // Android 7–9: папку по умолчанию без разрешения не создать.
    final BackupFolder? picked = await files.pickFolder();
    if (picked == null) {
      throw const BackupException(BackupErrorKind.saveCancelled);
    }
    await _setChosenFolder(picked);
    try {
      final SavedBackupFile? saved = await files.saveArchiveToFolder(
        archivePath,
        fileName,
        picked,
      );
      if (saved == null) {
        throw const BackupException(BackupErrorKind.saveCancelled);
      }
      return _SavedArchive(saved);
    } on BackupException catch (error) {
      if (error.kind == BackupErrorKind.folderUnavailable) {
        await _setChosenFolder(null);
      }
      rethrow;
    } on Object catch (error) {
      throw BackupException(
        BackupErrorKind.saveFailed,
        details: error.toString(),
      );
    }
  }

  Future<void> _recordExport(ExportRecord record) async {
    final List<ExportRecord> next = <ExportRecord>[record, ..._journal];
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

  /// Файлы `.asl` в текущей папке копий.
  Future<List<BackupFileEntry>> listBackupFiles() async {
    final BackupFolder? folder = backupFolder;
    if (folder == null) {
      return const <BackupFileEntry>[];
    }
    return listArchives(folder);
  }

  /// Системный выбор одного файла `.asl`.
  Future<BackupFileEntry?> pickArchiveFile() async {
    final BackupFileEntry? entry = await files.pickArchiveFile();
    if (entry == null) {
      return null;
    }
    if (!hasBackupFileExtension(entry.name)) {
      throw const BackupException(BackupErrorKind.wrongExtension);
    }
    return entry;
  }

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

  /// Находит файл записи журнала: по URI или (для старых записей) по имени
  /// в текущей папке копий.
  Future<BackupFileEntry?> resolveExportEntry(ExportRecord record) async {
    final String? uri = record.uri;
    if (uri != null && uri.isNotEmpty) {
      final BackupFileInfo? info = await files.fileInfo(uri);
      if (info == null) {
        return null;
      }
      return BackupFileEntry(
        uri: uri,
        name: info.name ?? record.fileName,
        modifiedAt: record.exportedAt,
        size: info.size ?? record.fileSize,
      );
    }
    final BackupFolder? folder = backupFolder;
    if (folder == null) {
      return null;
    }
    try {
      final List<BackupFileEntry> entries = await listArchives(folder);
      final String wanted = record.fileName.toLowerCase();
      for (final BackupFileEntry entry in entries) {
        if (entry.name.toLowerCase() == wanted) {
          return entry;
        }
      }
    } on BackupException {
      // Папка недоступна — считаем файл не найденным.
    }
    return null;
  }

  /// Проверяет и читает архив из записи журнала.
  Future<BackupCatalog> inspectExportRecord(ExportRecord record) async {
    final BackupFileEntry? entry = await resolveExportEntry(record);
    if (entry == null) {
      throw const BackupException(BackupErrorKind.fileMissing);
    }
    return inspectArchive(entry);
  }

  /// Отправляет файл записи журнала через системное меню «Поделиться».
  Future<void> shareExport(ExportRecord record) async {
    final BackupFileEntry? entry = await resolveExportEntry(record);
    if (entry == null) {
      throw const BackupException(BackupErrorKind.fileMissing);
    }
    await files.shareFile(entry.uri);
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
