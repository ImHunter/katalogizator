/// Где пользователь сохранил резервную копию.
enum BackupLocationKind { internalStorage, sdCard, downloads, other }

/// Разбирает имя вида из журнала или настроек; неизвестное значение — [other].
BackupLocationKind backupLocationKindFromName(String? name) {
  for (final BackupLocationKind kind in BackupLocationKind.values) {
    if (kind.name == name) {
      return kind;
    }
  }
  return BackupLocationKind.other;
}

/// Результат системного диалога «Сохранить как».
class SavedBackupFile {
  const SavedBackupFile({
    required this.fileName,
    required this.locationKind,
    this.folder,
    this.providerName,
    this.uri,
  });

  /// Фактическое имя файла после сохранения.
  final String fileName;

  final BackupLocationKind locationKind;

  /// Путь папки внутри выбранного носителя, например `Download/Entresol`.
  final String? folder;

  /// Название стороннего поставщика документов (Google Drive, «Файлы» и т. п.).
  final String? providerName;

  /// URI сохранённого документа; нужен для проверки, импорта и отправки.
  final String? uri;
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
  final String? kindName = text(info['kind']);
  final BackupLocationKind kind = switch (kindName) {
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
    uri: text(info['uri']),
  );
}
