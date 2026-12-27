import 'backup_save_info.dart';

/// Папка, выбранная пользователем для резервных копий.
///
/// [uri] — persistable tree URI, выданный системным выбором папки (SAF).
class BackupFolder {
  const BackupFolder({
    required this.locationKind,
    this.uri,
    this.folder,
    this.providerName,
    this.isDefault = false,
  });

  /// Tree URI выбранной папки; `null` у папки по умолчанию (MediaStore).
  final String? uri;
  final BackupLocationKind locationKind;
  final String? folder;
  final String? providerName;

  /// Папка по умолчанию «Documents/antresol» (Android 10+).
  final bool isDefault;
}

/// Файл `.asl`, найденный в папке резервных копий.
class BackupFileEntry {
  const BackupFileEntry({
    required this.uri,
    required this.name,
    this.modifiedAt,
    this.size,
  });

  final String uri;
  final String name;
  final DateTime? modifiedAt;
  final int? size;
}

/// Проверка, что сохранённый документ ещё на месте.
class BackupFileInfo {
  const BackupFileInfo({this.name, this.size});

  final String? name;
  final int? size;
}

/// Доступ к файлам резервных копий: системный выбор папки, запись и чтение.
///
/// Интерфейс отделён от платформенного канала, чтобы контроллер можно было
/// проверять тестами без Android.
abstract class BackupFileGateway {
  /// Папка по умолчанию, если платформа умеет писать в неё без выбора.
  Future<BackupFolder?> defaultFolder();

  /// Записывает архив в папку по умолчанию.
  Future<SavedBackupFile?> saveArchiveToDefault(
    String archivePath,
    String suggestedName,
  );

  /// «Сохранить как»: системный диалог выбора файла и места.
  Future<SavedBackupFile?> saveArchiveAs(
    String archivePath,
    String suggestedName,
  );

  /// Записывает архив в заранее выбранную папку.
  Future<SavedBackupFile?> saveArchiveToFolder(
    String archivePath,
    String suggestedName,
    BackupFolder folder,
  );

  /// Системный выбор папки. `null` — пользователь отменил выбор.
  Future<BackupFolder?> pickFolder();

  /// Файлы `.asl` в папке.
  Future<List<BackupFileEntry>> listArchives(BackupFolder folder);

  /// Копирует выбранный документ во временный файл и возвращает его путь.
  Future<String> openArchive(BackupFileEntry entry);

  /// Информация о сохранённом документе; `null` — файл не найден/недоступен.
  Future<BackupFileInfo?> fileInfo(String uri);

  /// Системный выбор одного файла резервной копии.
  Future<BackupFileEntry?> pickArchiveFile();

  /// Открывает системное меню «Поделиться» для документа.
  Future<void> shareFile(String uri);
}

/// Разбирает описание папки из платформенного канала.
BackupFolder? backupFolderFromPlatform(Object? info) {
  if (info is! Map) {
    return null;
  }
  String? text(Object? value) {
    if (value is! String) {
      return null;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  final String? uri = text(info['uri']);
  final bool isDefault = info['default'] == true;
  if (uri == null && !isDefault) {
    return null;
  }
  final String? kind = text(info['kind']);
  return BackupFolder(
    uri: uri,
    isDefault: isDefault,
    locationKind: switch (kind) {
      'internal' => BackupLocationKind.internalStorage,
      'sd' => BackupLocationKind.sdCard,
      'downloads' => BackupLocationKind.downloads,
      _ => BackupLocationKind.other,
    },
    folder: text(info['folder']),
    providerName: text(info['provider']),
  );
}

/// Разбирает результат проверки сохранённого документа.
BackupFileInfo? backupFileInfoFromPlatform(Object? info) {
  if (info is! Map || info['exists'] != true) {
    return null;
  }
  String? text(Object? value) {
    if (value is! String) {
      return null;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  final Object? size = info['size'];
  return BackupFileInfo(
    name: text(info['name']),
    size: size is int && size >= 0 ? size : null,
  );
}

/// Разбирает описание файла `.asl` из платформенного канала.
BackupFileEntry? backupFileEntryFromPlatform(Object? info) {
  if (info is! Map) {
    return null;
  }
  String? text(Object? value) {
    if (value is! String) {
      return null;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  final String? uri = text(info['uri']);
  final String? name = text(info['name']);
  if (uri == null || name == null) {
    return null;
  }
  final Object? modified = info['modifiedAt'];
  final Object? size = info['size'];
  return BackupFileEntry(
    uri: uri,
    name: name,
    modifiedAt: modified is int && modified > 0
        ? DateTime.fromMillisecondsSinceEpoch(modified)
        : null,
    size: size is int && size >= 0 ? size : null,
  );
}
