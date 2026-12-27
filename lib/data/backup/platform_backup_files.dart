import 'package:flutter/services.dart';

import 'backup_files.dart';
import 'backup_format.dart';
import 'backup_save_info.dart';

/// Доступ к файлам резервных копий через Android-канал `katalogizator/storage`.
class PlatformBackupFileGateway implements BackupFileGateway {
  const PlatformBackupFileGateway();

  static const MethodChannel _channel = MethodChannel('katalogizator/storage');

  @override
  Future<BackupFolder?> defaultFolder() async {
    try {
      final Map<Object?, Object?>? raw = await _channel
          .invokeMethod<Map<Object?, Object?>>('getDefaultBackupFolder');
      return backupFolderFromPlatform(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (error) {
      throw _mapError(error, BackupErrorKind.unknown);
    }
  }

  @override
  Future<SavedBackupFile?> saveArchiveToDefault(
    String archivePath,
    String suggestedName,
  ) async {
    try {
      final Map<Object?, Object?>? saved = await _channel
          .invokeMethod<Map<Object?, Object?>>(
            'saveBackupToDefault',
            <String, Object>{
              'sourcePath': archivePath,
              'fileName': suggestedName,
            },
          );
      return savedBackupFileFromPlatform(saved, fallbackName: suggestedName);
    } on MissingPluginException {
      throw const BackupException(BackupErrorKind.saveFailed);
    } on PlatformException catch (error) {
      throw _mapError(error, BackupErrorKind.saveFailed);
    }
  }

  @override
  Future<SavedBackupFile?> saveArchiveAs(
    String archivePath,
    String suggestedName,
  ) async {
    try {
      final Map<Object?, Object?>? saved = await _channel
          .invokeMethod<Map<Object?, Object?>>(
            'saveBackup',
            <String, Object>{
              'sourcePath': archivePath,
              'fileName': suggestedName,
            },
          );
      return savedBackupFileFromPlatform(saved, fallbackName: suggestedName);
    } on MissingPluginException {
      throw const BackupException(BackupErrorKind.saveFailed);
    } on PlatformException catch (error) {
      throw _mapError(error, BackupErrorKind.saveFailed);
    }
  }

  @override
  Future<SavedBackupFile?> saveArchiveToFolder(
    String archivePath,
    String suggestedName,
    BackupFolder folder,
  ) async {
    try {
      final Map<Object?, Object?>? saved = await _channel
          .invokeMethod<Map<Object?, Object?>>(
            'saveBackupToFolder',
            <String, Object>{
              'sourcePath': archivePath,
              'fileName': suggestedName,
              'treeUri': folder.uri!,
            },
          );
      return savedBackupFileFromPlatform(saved, fallbackName: suggestedName);
    } on MissingPluginException {
      throw const BackupException(BackupErrorKind.saveFailed);
    } on PlatformException catch (error) {
      throw _mapError(error, BackupErrorKind.saveFailed);
    }
  }

  @override
  Future<BackupFolder?> pickFolder() async {
    try {
      final Map<Object?, Object?>? raw = await _channel
          .invokeMethod<Map<Object?, Object?>>('pickBackupFolder');
      return backupFolderFromPlatform(raw);
    } on MissingPluginException {
      throw const BackupException(BackupErrorKind.unknown);
    } on PlatformException catch (error) {
      throw _mapError(error, BackupErrorKind.unknown);
    }
  }

  @override
  Future<List<BackupFileEntry>> listArchives(BackupFolder folder) async {
    try {
      final List<Object?>? raw = folder.isDefault
          ? await _channel.invokeListMethod<Object?>(
              'listDefaultBackupFolder',
            )
          : await _channel.invokeListMethod<Object?>(
              'listBackupFolder',
              <String, Object>{'treeUri': folder.uri!},
            );
      if (raw == null) {
        return const <BackupFileEntry>[];
      }
      final List<BackupFileEntry> entries = <BackupFileEntry>[];
      for (final Object? item in raw) {
        final BackupFileEntry? entry = backupFileEntryFromPlatform(item);
        if (entry != null) {
          entries.add(entry);
        }
      }
      return entries;
    } on MissingPluginException {
      throw const BackupException(BackupErrorKind.readFailed);
    } on PlatformException catch (error) {
      throw _mapError(error, BackupErrorKind.readFailed);
    }
  }

  @override
  Future<String> openArchive(BackupFileEntry entry) async {
    try {
      final String? path = await _channel.invokeMethod<String>(
        'copyBackupDocument',
        <String, Object>{'documentUri': entry.uri},
      );
      if (path == null || path.isEmpty) {
        throw const BackupException(BackupErrorKind.readFailed);
      }
      return path;
    } on MissingPluginException {
      throw const BackupException(BackupErrorKind.readFailed);
    } on PlatformException catch (error) {
      throw _mapError(error, BackupErrorKind.readFailed);
    }
  }

  @override
  Future<BackupFileInfo?> fileInfo(String uri) async {
    try {
      final Map<Object?, Object?>? raw = await _channel
          .invokeMethod<Map<Object?, Object?>>(
            'getBackupFileInfo',
            <String, Object>{'uri': uri},
          );
      return backupFileInfoFromPlatform(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (_) {
      // Файл могли удалить или отозвать доступ к папке.
      return null;
    }
  }

  @override
  Future<BackupFileEntry?> pickArchiveFile() async {
    try {
      final Map<Object?, Object?>? raw = await _channel
          .invokeMethod<Map<Object?, Object?>>('pickBackupFile');
      return backupFileEntryFromPlatform(raw);
    } on MissingPluginException {
      throw const BackupException(BackupErrorKind.readFailed);
    } on PlatformException catch (error) {
      throw _mapError(error, BackupErrorKind.readFailed);
    }
  }

  @override
  Future<void> shareFile(String uri) async {
    try {
      await _channel.invokeMethod<void>(
        'shareBackupFile',
        <String, Object>{'uri': uri},
      );
    } on MissingPluginException {
      throw const BackupException(BackupErrorKind.unknown);
    } on PlatformException catch (error) {
      throw _mapError(error, BackupErrorKind.unknown);
    }
  }

  BackupException _mapError(PlatformException error, BackupErrorKind fallback) {
    final BackupErrorKind kind = switch (error.code) {
      'folder_unavailable' => BackupErrorKind.folderUnavailable,
      'save_failed' => BackupErrorKind.saveFailed,
      'read_failed' => BackupErrorKind.readFailed,
      _ => fallback,
    };
    return BackupException(kind, details: error.message ?? error.code);
  }
}
