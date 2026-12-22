import 'dart:io';
import 'dart:typed_data';

import '../core/settings/settings_storage.dart';
import 'catalog_store.dart';
import 'models/entity.dart';
import 'models/item_photo.dart';
import 'photo_file_name.dart';
import 'photo_service.dart';

/// Что мешало конвертировать конкретное фото.
enum PhotoConversionErrorKind { fileMissing, encodeFailed, writeFailed, other }

/// Ошибка конвертации одного фото.
class PhotoConversionError {
  const PhotoConversionError({
    required this.entityName,
    required this.photoId,
    required this.kind,
  });

  final String entityName;
  final String photoId;
  final PhotoConversionErrorKind kind;
}

/// Прогресс: сколько фото уже обработано (успешно или с ошибкой).
class PhotoConversionProgress {
  const PhotoConversionProgress({required this.done, required this.total});

  final int done;
  final int total;
}

/// Итог смены режима хранения фото.
class PhotoConversionResult {
  const PhotoConversionResult({
    required this.total,
    required this.converted,
    required this.errors,
    this.saveError,
  });

  final int total;
  final int converted;
  final List<PhotoConversionError> errors;

  /// Каталог не удалось сохранить: файлы-исходники не удалены.
  final String? saveError;

  int get failed => errors.length;
}

class _ConversionException implements Exception {
  const _ConversionException(this.kind);

  final PhotoConversionErrorKind kind;

  @override
  String toString() => 'Conversion error: $kind';
}

/// Переносит фотографии каталога между базой и файлами (FR-40).
///
/// Изменения применяются одним пакетом и сохраняются одним снимком каталога;
/// исходные файлы «в файлах» → «в базе» удаляются только после успешного
/// сохранения. Ошибка на одном фото не останавливает остальные.
class PhotoConverter {
  PhotoConverter({
    required this.dataRoot,
    Future<Uint8List> Function(String sourcePath)? encode,
  }) : _encode = encode ?? encodePhotoForDatabase;

  /// Папка данных приложения: фото лежат в `<dataRoot>/photos`.
  final String dataRoot;

  final Future<Uint8List> Function(String sourcePath) _encode;

  /// Сколько фото предстоит конвертировать в режим [target].
  int countToConvert(CatalogStore store, PhotoStorageMode target) {
    int count = 0;
    for (final Entity entity in _entities(store)) {
      for (final ItemPhoto photo in entity.photos) {
        if (_needsConversion(photo, target)) {
          count++;
        }
      }
    }
    return count;
  }

  /// Конвертирует все фото каталога в режим [target].
  Future<PhotoConversionResult> convert(
    CatalogStore store,
    PhotoStorageMode target, {
    void Function(PhotoConversionProgress progress)? onProgress,
  }) async {
    final List<Entity> entities = _entities(store);
    final int total = countToConvert(store, target);
    final Map<String, List<ItemPhoto>> replacements =
        <String, List<ItemPhoto>>{};
    final List<PhotoConversionError> errors = <PhotoConversionError>[];
    final List<String> filesToDelete = <String>[];
    final Directory photosDir = Directory('$dataRoot/photos');
    final Set<String> usedPaths = <String>{
      for (final Entity entity in entities)
        for (final ItemPhoto photo in entity.photos)
          if (photo.path != null) photo.path!,
    };
    int processed = 0;
    int converted = 0;

    for (final Entity entity in entities) {
      List<ItemPhoto>? updated;
      for (int index = 0; index < entity.photos.length; index++) {
        final ItemPhoto photo = entity.photos[index];
        if (!_needsConversion(photo, target)) {
          continue;
        }
        try {
          final ItemPhoto result = target == PhotoStorageMode.database
              ? await _toDatabase(photo, photosDir, filesToDelete)
              : await _toFile(
                  entity,
                  photo,
                  photosDir,
                  usedPaths,
                  () => store.photoBytes(photo),
                );
          updated ??= List<ItemPhoto>.of(entity.photos);
          updated[index] = result;
          converted++;
        } on _ConversionException catch (e) {
          errors.add(
            PhotoConversionError(
              entityName: entity.name,
              photoId: photo.id,
              kind: e.kind,
            ),
          );
        } on Object {
          errors.add(
            PhotoConversionError(
              entityName: entity.name,
              photoId: photo.id,
              kind: PhotoConversionErrorKind.other,
            ),
          );
        }
        processed++;
        onProgress?.call(
          PhotoConversionProgress(done: processed, total: total),
        );
      }
      if (updated != null) {
        replacements[entity.id] = updated;
      }
    }

    if (replacements.isNotEmpty) {
      store.replaceEntityPhotos(replacements);
      await store.flush();
      if (store.lastSaveError != null) {
        // Исходные файлы не удаляем: в базе остался прежний снимок.
        return PhotoConversionResult(
          total: total,
          converted: converted,
          errors: errors,
          saveError: store.lastSaveError.toString(),
        );
      }
      for (final String path in filesToDelete) {
        final File file = File(path);
        if (file.existsSync()) {
          try {
            file.deleteSync();
          } on Object {
            // Файл больше не нужен; его отсутствие не критично.
          }
        }
      }
    }

    return PhotoConversionResult(
      total: total,
      converted: converted,
      errors: errors,
    );
  }

  static bool _needsConversion(ItemPhoto photo, PhotoStorageMode target) =>
      target == PhotoStorageMode.database
      ? photo.path != null
      : photo.inDatabase;

  static List<Entity> _entities(CatalogStore store) => <Entity>[
    ...store.anchors,
    ...store.boxes,
    ...store.items,
  ];

  Future<ItemPhoto> _toFile(
    Entity entity,
    ItemPhoto photo,
    Directory photosDir,
    Set<String> usedPaths,
    Future<Uint8List?> Function() loadBytes,
  ) async {
    final String? sourcePath = photo.sourcePath;
    if (photo.origin == PhotoOrigin.gallery &&
        sourcePath != null &&
        sourcePath.isNotEmpty &&
        File(sourcePath).existsSync() &&
        !usedPaths.contains(sourcePath)) {
      // Галерейное фото возвращаем по исходному пути, если он доступен.
      usedPaths.add(sourcePath);
      return photo.copyWith(path: sourcePath, clearBytes: true);
    }
    final Uint8List? bytes = photo.bytes ?? await loadBytes();
    if (bytes == null || bytes.isEmpty) {
      throw const _ConversionException(PhotoConversionErrorKind.other);
    }

    final String baseName = photoFileName(
      kind: entity.kind,
      entityId: entity.id,
      entityName: entity.name,
      photoId: photo.id,
    );
    String path = '${photosDir.path}/$baseName';
    int attempt = 1;
    while (usedPaths.contains(path)) {
      attempt++;
      path = '${photosDir.path}/${withFileNameSuffix(baseName, attempt)}';
    }
    usedPaths.add(path);

    try {
      photosDir.createSync(recursive: true);
      final File target = File(path);
      final File temp = File('$path.tmp');
      temp.writeAsBytesSync(bytes, flush: true);
      final DateTime? date = photo.modifiedAt ?? photo.createdAt;
      if (date != null) {
        temp.setLastModifiedSync(date);
      }
      if (target.existsSync()) {
        target.deleteSync();
      }
      temp.renameSync(path);
    } on Object {
      throw const _ConversionException(PhotoConversionErrorKind.writeFailed);
    }
    return photo.copyWith(path: path, clearBytes: true);
  }

  Future<ItemPhoto> _toDatabase(
    ItemPhoto photo,
    Directory photosDir,
    List<String> filesToDelete,
  ) async {
    final String path = photo.path!;
    final File file = File(path);
    if (!file.existsSync()) {
      throw const _ConversionException(PhotoConversionErrorKind.fileMissing);
    }
    final Uint8List bytes;
    try {
      bytes = await _encode(path);
    } on Object {
      throw const _ConversionException(PhotoConversionErrorKind.encodeFailed);
    }
    if (bytes.isEmpty) {
      throw const _ConversionException(PhotoConversionErrorKind.encodeFailed);
    }
    final String normalized = path.replaceAll('\\', '/');
    final String photosPrefix = '${photosDir.path.replaceAll('\\', '/')}/';
    if (normalized.startsWith(photosPrefix)) {
      filesToDelete.add(path);
    }
    return photo.copyWith(
      bytes: bytes,
      clearPath: true,
      sourcePath: photo.origin == PhotoOrigin.gallery
          ? (photo.sourcePath ?? path)
          : photo.sourcePath,
    );
  }
}
