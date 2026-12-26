import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/settings/settings_storage.dart';
import '../../data/backup/backup_format.dart';
import '../../data/backup/backup_save_info.dart';
import '../../data/backup/backup_service.dart';
import '../../data/catalog_store.dart';

/// Сохраняет готовый архив через системный диалог «Сохранить как».
///
/// Возвращает `null`, если пользователь отменил сохранение.
typedef BackupArchiveSaver = Future<SavedBackupFile?> Function(
  String archivePath,
  String suggestedName,
);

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

/// Действия резервной копии: сборка архива, его сохранение и выбор файла.
///
/// Платформенные плагины подключаются снаружи (в `main.dart`), поэтому класс
/// проверяется тестами без нативных каналов.
class BackupController {
  BackupController({
    required this.service,
    required this.store,
    required this.pickArchive,
    required this.saveArchive,
    Future<Directory> Function()? temporaryDirectory,
    DateTime Function()? now,
  }) : _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory,
       _now = now ?? DateTime.now;

  final CatalogBackupService service;
  final CatalogStore store;
  final Future<String?> Function() pickArchive;
  final BackupArchiveSaver saveArchive;
  final Future<Directory> Function() _temporaryDirectory;
  final DateTime Function() _now;

  /// Собирает архив, сохраняет его через «Сохранить как» и возвращает итог.
  Future<BackupExportResult> export({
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
      final SavedBackupFile? saved;
      try {
        saved = await saveArchive(targetPath, fileName);
      } on BackupException {
        rethrow;
      } on Object catch (error) {
        throw BackupException(
          BackupErrorKind.saveFailed,
          details: error.toString(),
        );
      }
      if (saved == null) {
        throw const BackupException(BackupErrorKind.saveCancelled);
      }
      return BackupExportResult(
        saved: saved,
        anchorCount: archive.anchorCount,
        boxCount: archive.boxCount,
        itemCount: archive.itemCount,
        photoCount: archive.photoCount,
        skippedPhotos: archive.skippedPhotos,
      );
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

  /// Даёт выбрать файл с расширением резервной копии и проверяет его.
  /// `null` — выбор отменён.
  Future<BackupCatalog?> pickAndInspect() async {
    final String? path = await pickArchive();
    if (path == null) {
      return null;
    }
    if (!hasBackupFileExtension(path)) {
      throw const BackupException(BackupErrorKind.wrongExtension);
    }
    return service.inspect(path);
  }

  /// Применяет проверенную копию к каталогу.
  Future<BackupImportResult> applyImport(
    BackupCatalog catalog, {
    required PhotoStorageMode mode,
    void Function(BackupImportProgress progress)? onProgress,
  }) {
    return service.importCatalog(
      store,
      catalog,
      mode: mode,
      onProgress: onProgress,
    );
  }
}
