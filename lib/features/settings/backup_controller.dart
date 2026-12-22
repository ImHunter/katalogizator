import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/settings/settings_storage.dart';
import '../../data/backup/backup_format.dart';
import '../../data/backup/backup_service.dart';
import '../../data/catalog_store.dart';

/// Действия резервной копии: сборка архива, выбор файла и «Поделиться».
///
/// Платформенные плагины подключаются снаружи (в `main.dart`), поэтому класс
/// проверяется тестами без нативных каналов.
class BackupController {
  BackupController({
    required this.service,
    required this.store,
    required this.pickArchive,
    required this.shareArchive,
    Future<Directory> Function()? temporaryDirectory,
    DateTime Function()? now,
  }) : _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory,
       _now = now ?? DateTime.now;

  final CatalogBackupService service;
  final CatalogStore store;
  final Future<String?> Function() pickArchive;
  final Future<void> Function(String archivePath) shareArchive;
  final Future<Directory> Function() _temporaryDirectory;
  final DateTime Function() _now;

  /// Собирает архив, отдаёт его в системное «Поделиться» и возвращает итог.
  Future<BackupExportResult> export({
    void Function(BackupExportProgress progress)? onProgress,
  }) async {
    final Directory temp = await _temporaryDirectory();
    final Directory dir = Directory('${temp.path}/katalogizator-backup');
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
    final String targetPath = '${dir.path}/${backupFileName(_now())}';
    final BackupExportResult result = await service.export(
      store.snapshot(),
      targetPath,
      onProgress: onProgress,
      loadBytes: store.photoBytes,
    );
    await shareArchive(result.filePath);
    return result;
  }

  /// Даёт выбрать архив и проверяет его. `null` — выбор отменён.
  Future<BackupCatalog?> pickAndInspect() async {
    final String? path = await pickArchive();
    if (path == null) {
      return null;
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
