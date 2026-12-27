import 'package:katalogizator/data/backup/backup_files.dart';
import 'package:katalogizator/data/backup/backup_save_info.dart';

/// Фейковый доступ к файлам резервных копий для тестов без Android.
class FakeBackupFileGateway implements BackupFileGateway {
  BackupFolder? defaultFolderValue;
  BackupFolder? pickedFolder;
  List<BackupFileEntry> entries = <BackupFileEntry>[];
  SavedBackupFile? savedDefault;

  Future<SavedBackupFile?> Function(String archivePath, String suggestedName)?
  onSaveToDefault;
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
  Future<BackupFileInfo?> Function(String uri)? onFileInfo;
  Future<BackupFileEntry?> Function()? onPickArchiveFile;
  Future<void> Function(String uri)? onShareFile;

  int saveAsCalls = 0;
  int saveToFolderCalls = 0;
  int saveToDefaultCalls = 0;
  int pickFolderCalls = 0;
  int openArchiveCalls = 0;
  int fileInfoCalls = 0;
  int pickArchiveFileCalls = 0;
  int shareCalls = 0;

  @override
  Future<BackupFolder?> defaultFolder() {
    return Future<BackupFolder?>.value(defaultFolderValue);
  }

  @override
  Future<SavedBackupFile?> saveArchiveToDefault(
    String archivePath,
    String suggestedName,
  ) {
    saveToDefaultCalls++;
    final Future<SavedBackupFile?> Function(String, String)? handler =
        onSaveToDefault;
    if (handler != null) {
      return handler(archivePath, suggestedName);
    }
    return Future<SavedBackupFile?>.value(savedDefault);
  }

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

  @override
  Future<BackupFileInfo?> fileInfo(String uri) {
    fileInfoCalls++;
    final Future<BackupFileInfo?> Function(String)? handler = onFileInfo;
    if (handler == null) {
      return Future<BackupFileInfo?>.value();
    }
    return handler(uri);
  }

  @override
  Future<BackupFileEntry?> pickArchiveFile() {
    pickArchiveFileCalls++;
    final Future<BackupFileEntry?> Function()? handler = onPickArchiveFile;
    if (handler == null) {
      return Future<BackupFileEntry?>.value();
    }
    return handler();
  }

  @override
  Future<void> shareFile(String uri) {
    shareCalls++;
    final Future<void> Function(String)? handler = onShareFile;
    if (handler == null) {
      return Future<void>.value();
    }
    return handler(uri);
  }
}
