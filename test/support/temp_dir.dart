import 'dart:io';

/// Удаляет временную папку теста, переживая кратковременные блокировки файлов.
///
/// На Windows антивирус или индексатор иногда ещё держит файл, поэтому
/// удаление повторяется несколько раз с небольшой паузой.
Future<void> deleteTempDirectory(Directory directory) async {
  for (int attempt = 0; attempt < 5; attempt++) {
    if (!directory.existsSync()) {
      return;
    }
    try {
      directory.deleteSync(recursive: true);
      return;
    } on FileSystemException {
      if (attempt == 4) {
        rethrow;
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
}
