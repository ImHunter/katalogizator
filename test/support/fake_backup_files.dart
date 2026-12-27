import 'package:katalogizator/data/backup/backup_files.dart';
import 'package:katalogizator/data/backup/backup_save_info.dart';

/// Фейковый доступ к файлам резервных копий для тестов без Android.
class FakeBackupFileGateway implements BackupFileGateway {
  BackupFolder? pickedFolder;
  List<BackupFileEntry> entries = <BackupFileEntry>[];

  Future<SavedBackupFile?> Function(String archivePath, String suggestedName)?
  onSaveAs;
  Future<SavedBackupFile?> Function(
    String archivePath,
    String suggestedName,
    BackupFolder folder,
  )?
  onSaveToFolder;
  Future<BackupFolder?> Function()? onPickFolder;
  Future<List<BackupFileEntry>> Function(BackupFolder folder)?
  onListArchives;
  Future<String> Function(BackupFileEntry entry)? onOpenArchive;

  int saveAsCalls = 0;
  int saveToFolderCalls = 0;
  int pickFolderCalls = 0;
  int openArchiveCalls = 0;

  @override
  Future<SavedBackupFile?> saveArchiveAs(
    String archivePath,
    String suggestedName,
  ) {
    saveAsCalls++;
    final Future<SavedBackupFile?> Function(String, String)? handler = onSaveAs;
    if (handler == null) {
      return Future<SavedBackupFile?>.value();
    }
    return handler(archivePath, suggestedName);
  }

  @override
  Future<SavedBackupFile?> saveArchiveToFolder(
    String archivePath,
    String suggestedName,
    BackupFolder folder,
  ) {
    saveToFolderCalls++;
    final Future<SavedBackupFile?> Function(String, String, BackupFolder)?
    handler = onSaveToFolder;
    if (handler == null) {
      return Future<SavedBackupFile?>.value();
    }
    return handler(archivePath, suggestedName, folder);
  }

  @override
  Future<BackupFolder?> pickFolder() {
    pickFolderCalls++;
    final Future<BackupFolder?> Function()? handler = onPickFolder;
    if (handler != null) {
      return handler();
    }
    return Future<BackupFolder?>.value(pickedFolder);
  }

  @override
  Future<List<BackupFileEntry>> listArchives(BackupFolder folder) {
    final Future<List<BackupFileEntry>> Function(BackupFolder)? handler =
        onListArchives;
    if (handler != null) {
      return handler(folder);
    }
    return Future<List<BackupFileEntry>>.value(entries);
  }

  @override
  Future<String> openArchive(BackupFileEntry entry) {
    openArchiveCalls++;
    final Future<String> Function(BackupFileEntry)? handler = onOpenArchive;
    if (handler == null) {
      throw StateError('openArchive is not configured');
    }
    return handler(entry);
  }
}
