/// Где пользователь сохранил резервную копию.
enum BackupLocationKind { internalStorage, sdCard, downloads, other }

/// Результат системного диалога «Сохранить как».
class SavedBackupFile {
  const SavedBackupFile({
    required this.fileName,
    required this.locationKind,
    this.folder,
    this.providerName,
  });

  /// Фактическое имя файла после сохранения.
  final String fileName;

  final BackupLocationKind locationKind;

  /// Путь папки внутри выбранного носителя, например `Download/Entresol`.
  final String? folder;

  /// Название стороннего поставщика документов (Google Drive, «Файлы» и т. п.).
  final String? providerName;
}

/// Разбирает ответ платформенного канала `saveBackup`.
///
/// `null` означает, что пользователь отменил сохранение.
SavedBackupFile? savedBackupFileFromPlatform(
  Map<Object?, Object?>? info, {
  required String fallbackName,
}) {
  if (info == null) {
    return null;
  }
  String? text(Object? value) {
    if (value is! String) {
      return null;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  final String name = text(info['name']) ?? fallbackName;
  final BackupLocationKind kind = switch (text(info['kind'])) {
    'internal' => BackupLocationKind.internalStorage,
    'sd' => BackupLocationKind.sdCard,
    'downloads' => BackupLocationKind.downloads,
    _ => BackupLocationKind.other,
  };
  return SavedBackupFile(
    fileName: name,
    locationKind: kind,
    folder: text(info['folder']),
    providerName: text(info['provider']),
  );
}
