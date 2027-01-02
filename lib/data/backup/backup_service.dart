import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';

import '../../core/settings/settings_storage.dart';
import '../catalog_store.dart';
import '../db/catalog_persistence.dart';
import '../models/anchor.dart';
import '../models/box.dart';
import '../models/entity.dart';
import '../models/item.dart';
import '../models/item_photo.dart';
import '../models/tag.dart';
import '../models/tag_type.dart';
import '../photo_file_name.dart';
import '../photo_service.dart';
import 'backup_format.dart';

/// Сигнальный файл фиксирован; всё длиннее — признак подделки архива.
const int _kMarkerReadLimitBytes = 1024;

/// Преобразование байтов фото для режима «в базе».
typedef BackupPhotoEncoder = Future<Uint8List> Function(Uint8List bytes);

/// Прогресс экспорта: сколько фото уже обработано.
class BackupExportProgress {
  const BackupExportProgress({required this.done, required this.total});

  final int done;
  final int total;
}

/// Пределы распаковки резервной копии.
///
/// Защищают память и диск от ZIP-бомб: поддельный архив с миллионами записей
/// или гигантскими файлами отклоняется до того, как содержимое будет прочитано.
/// Значения с большим запасом покрывают личный каталог с тысячами фотографий.
class BackupLimits {
  const BackupLimits({
    this.maxEntries = 20000,
    this.maxDataBytes = 64 * 1024 * 1024,
    this.maxPhotoBytes = 32 * 1024 * 1024,
    this.maxTotalBytes = 2 * 1024 * 1024 * 1024,
  });

  /// Максимум файлов в архиве (фото, `data.json` и сигнальный файл).
  final int maxEntries;

  /// Максимум несжатого размера `data.json`.
  final int maxDataBytes;

  /// Максимум несжатого размера одного фото.
  final int maxPhotoBytes;

  /// Максимум суммарного несжатого размера всех файлов архива.
  final int maxTotalBytes;
}

/// Готовый архив до сохранения в выбранное пользователем место.
class BackupArchive {
  const BackupArchive({
    required this.filePath,
    required this.anchorCount,
    required this.boxCount,
    required this.itemCount,
    required this.photoCount,
    required this.skippedPhotos,
  });

  final String filePath;
  final int anchorCount;
  final int boxCount;
  final int itemCount;
  final int photoCount;

  /// Сколько фото не удалось включить в архив (файл недоступен).
  final int skippedPhotos;
}

/// Прогресс импорта: сколько фото уже перенесено.
class BackupImportProgress {
  const BackupImportProgress({required this.done, required this.total});

  final int done;
  final int total;
}

/// Итог импорта.
class BackupImportResult {
  const BackupImportResult({
    required this.anchorCount,
    required this.boxCount,
    required this.itemCount,
    required this.photoCount,
    required this.repairs,
  });

  final int anchorCount;
  final int boxCount;
  final int itemCount;
  final int photoCount;

  /// Сколько связей починил импорт по правилам модели.
  final int repairs;
}

/// Резервная копия каталога: файл `.asl` (внутри ZIP) с `data.json` и папкой
/// `photos/`.
///
/// Экспорт пишет фото файлами в архив независимо от режима хранения.
/// Импорт раскладывает фото по текущему режиму устройства, чинит битые связи
/// и заменяет каталог целиком одной операцией.
class CatalogBackupService {
  CatalogBackupService({
    required this.dataRoot,
    BackupPhotoEncoder? encodePhoto,
    DateTime Function()? now,
    this.limits = const BackupLimits(),
  }) : _encodePhoto = encodePhoto ?? encodePhotoBytesForDatabase,
       _now = now ?? DateTime.now;

  /// Папка данных приложения: сюда импорт кладёт фото в режиме «в файлах».
  final String dataRoot;

  /// Пределы распаковки; тесты подменяют их малыми значениями.
  final BackupLimits limits;

  final BackupPhotoEncoder _encodePhoto;
  final DateTime Function() _now;

  /// Собирает архив из снимка [data] в файл [targetPath].
  Future<BackupArchive> export(
    CatalogData data,
    String targetPath, {
    void Function(BackupExportProgress progress)? onProgress,
    Future<Uint8List?> Function(ItemPhoto photo)? loadBytes,
  }) async {
    final File target = File(targetPath);
    final List<ItemPhoto> photos = <ItemPhoto>[
      for (final Anchor anchor in data.anchors) ...anchor.photos,
      for (final Box box in data.boxes) ...box.photos,
      for (final Item item in data.items) ...item.photos,
    ];
    final int total = photos.length;
    final Map<String, String> photoFiles = <String, String>{};
    final ZipFileEncoder encoder = ZipFileEncoder();
    bool opened = false;
    int done = 0;
    int included = 0;
    int skipped = 0;
    try {
      target.parent.createSync(recursive: true);
      if (target.existsSync()) {
        target.deleteSync();
      }
      encoder.create(targetPath);
      opened = true;
      for (final ItemPhoto photo in photos) {
        final Uint8List? bytes = await _photoBytes(photo, loadBytes);
        if (bytes != null && bytes.isNotEmpty) {
          final String extension = photoFileExtension(bytes);
          final String entryName = 'photos/${photo.id}.$extension';
          final ArchiveFile entry = ArchiveFile.bytes(entryName, bytes)
            ..compression = CompressionType.none
            ..lastModTime =
                (photo.modifiedAt ?? photo.createdAt ?? _now())
                    .toUtc()
                    .millisecondsSinceEpoch ~/
                1000;
          encoder.addArchiveFile(entry);
          photoFiles[photo.id] = entryName;
          included++;
        } else {
          skipped++;
        }
        done++;
        onProgress?.call(BackupExportProgress(done: done, total: total));
      }
      final Map<String, Object?> payload = encodeBackupCatalog(
        data,
        photoFiles,
        exportedAt: _now(),
      );
      final ArchiveFile markerEntry = ArchiveFile.string(
        kBackupMarkerFileName,
        kBackupMarkerContent,
      )..lastModTime = _now().toUtc().millisecondsSinceEpoch ~/ 1000;
      encoder.addArchiveFile(markerEntry);
      final ArchiveFile jsonEntry = ArchiveFile.string(
        'data.json',
        const JsonEncoder.withIndent('  ').convert(payload),
      )..lastModTime = _now().toUtc().millisecondsSinceEpoch ~/ 1000;
      encoder.addArchiveFile(jsonEntry);
      await encoder.close();
      opened = false;
    } on Object catch (error) {
      if (opened) {
        try {
          await encoder.close();
        } on Object {
          // Архив уже не нужен.
        }
      }
      try {
        if (target.existsSync()) {
          target.deleteSync();
        }
      } on Object {
        // Не смогли удалить недописанный архив — не мешает сообщить об ошибке.
      }
      if (error is BackupException) {
        rethrow;
      }
      throw BackupException(
        BackupErrorKind.writeFailed,
        details: error.toString(),
      );
    }
    return BackupArchive(
      filePath: targetPath,
      anchorCount: data.anchors.length,
      boxCount: data.boxes.length,
      itemCount: data.items.length,
      photoCount: included,
      skippedPhotos: skipped,
    );
  }

  /// Читает и проверяет `data.json`, не доставая сами фотографии.
  Future<BackupCatalog> inspect(String archivePath) async {
    final File file = File(archivePath);
    final InputFileStream input;
    try {
      if (!file.existsSync()) {
        throw const BackupException(BackupErrorKind.readFailed);
      }
      input = InputFileStream(archivePath);
    } on BackupException {
      rethrow;
    } on Object catch (error) {
      throw BackupException(
        BackupErrorKind.readFailed,
        details: error.toString(),
      );
    }
    try {
      final Archive archive = _decodeArchive(input);
      _validateArchive(archive);
      final ArchiveFile? markerEntry = _findFile(
        archive,
        kBackupMarkerFileName,
      );
      if (markerEntry == null) {
        throw const BackupException(BackupErrorKind.markerMissing);
      }
      final Uint8List? markerBytes;
      try {
        markerBytes = markerEntry.readBytes();
      } finally {
        await _closeEntry(markerEntry);
      }
      if (markerBytes == null ||
          markerBytes.length > _kMarkerReadLimitBytes ||
          utf8.decode(markerBytes, allowMalformed: true).trim() !=
              kBackupMarkerContent) {
        throw const BackupException(BackupErrorKind.markerMissing);
      }
      final ArchiveFile? jsonEntry = _findFile(archive, 'data.json');
      if (jsonEntry == null) {
        throw const BackupException(BackupErrorKind.invalidData);
      }
      final Uint8List? bytes;
      try {
        bytes = jsonEntry.readBytes();
      } finally {
        await _closeEntry(jsonEntry);
      }
      if (bytes == null) {
        throw const BackupException(BackupErrorKind.invalidData);
      }
      if (bytes.length > limits.maxDataBytes) {
        throw _limitExceeded('data.json is ${bytes.length} bytes');
      }
      final Object? json;
      try {
        json = jsonDecode(utf8.decode(bytes));
      } on FormatException {
        throw const BackupException(BackupErrorKind.invalidData);
      }
      final BackupCatalog catalog = decodeBackupCatalog(
        json,
        archivePath: archivePath,
      );
      final Set<String> files = <String>{
        for (final ArchiveFile entry in archive.files)
          if (entry.isFile) entry.name,
      };
      for (final BackupPhoto photo in _allPhotos(catalog)) {
        if (!files.contains(photo.file)) {
          throw const BackupException(BackupErrorKind.photoMissing);
        }
      }
      return catalog;
    } on BackupException {
      rethrow;
    } on ArchiveException catch (error) {
      throw BackupException(
        BackupErrorKind.damagedArchive,
        details: error.toString(),
      );
    } on FileSystemException catch (error) {
      throw BackupException(
        BackupErrorKind.readFailed,
        details: error.toString(),
      );
    } on Object catch (error) {
      throw BackupException(
        BackupErrorKind.damagedArchive,
        details: error.toString(),
      );
    } finally {
      try {
        await input.close();
      } on Object {
        // Закрытие файла уже не влияет на результат.
      }
    }
  }

  /// Переносит [catalog] в [store], раскладывая фото по режиму [mode].
  Future<BackupImportResult> importCatalog(
    CatalogStore store,
    BackupCatalog catalog, {
    required PhotoStorageMode mode,
    void Function(BackupImportProgress progress)? onProgress,
  }) async {
    await store.flush();
    final CatalogData before = store.snapshot();
    final List<String> writtenFiles = <String>[];
    final InputFileStream input;
    try {
      input = InputFileStream(catalog.archivePath);
    } on Object catch (error) {
      throw BackupException(
        BackupErrorKind.readFailed,
        details: error.toString(),
      );
    }
    bool committed = false;
    try {
      final Archive archive = _decodeArchive(input);
      _validateArchive(archive);
      final Map<String, ArchiveFile> entries = <String, ArchiveFile>{
        for (final ArchiveFile entry in archive.files)
          if (entry.isFile) entry.name: entry,
      };
      if (!entries.containsKey(kBackupMarkerFileName)) {
        throw const BackupException(BackupErrorKind.markerMissing);
      }

      Future<Uint8List> readPhoto(BackupPhoto photo) async {
        final ArchiveFile? entry = entries[photo.file];
        if (entry == null) {
          throw const BackupException(BackupErrorKind.photoMissing);
        }
        final Uint8List? bytes;
        try {
          bytes = entry.readBytes();
        } on ArchiveException catch (error) {
          throw BackupException(
            BackupErrorKind.damagedArchive,
            details: error.toString(),
          );
        } finally {
          await _closeEntry(entry);
        }
        if (bytes == null || bytes.isEmpty) {
          throw const BackupException(BackupErrorKind.photoMissing);
        }
        if (bytes.length > limits.maxPhotoBytes) {
          throw _limitExceeded('photo ${photo.file} is ${bytes.length} bytes');
        }
        return bytes;
      }

      final int totalPhotos = catalog.photoCount;
      int donePhotos = 0;
      final Set<String> usedPaths = <String>{};

      Future<List<ItemPhoto>> materialize(
        EntityKind kind,
        String entityId,
        String entityName,
        List<BackupPhoto> photos,
      ) async {
        final List<ItemPhoto> result = <ItemPhoto>[];
        for (final BackupPhoto photo in photos) {
          final Uint8List bytes = await readPhoto(photo);
          final ItemPhoto itemPhoto;
          if (mode == PhotoStorageMode.database) {
            final Uint8List encoded;
            try {
              encoded = await _encodePhoto(bytes);
            } on Object catch (error) {
              throw BackupException(
                BackupErrorKind.photoEncode,
                details: error.toString(),
              );
            }
            if (encoded.isEmpty) {
              throw const BackupException(BackupErrorKind.photoEncode);
            }
            itemPhoto = ItemPhoto(
              id: photo.id,
              bytes: encoded,
              caption: photo.caption,
              origin: photo.origin,
              createdAt: photo.createdAt,
              modifiedAt: photo.modifiedAt,
            );
          } else {
            final String path = _writeImportedPhoto(
              kind: kind,
              entityId: entityId,
              entityName: entityName,
              photo: photo,
              bytes: bytes,
              usedPaths: usedPaths,
              writtenFiles: writtenFiles,
            );
            itemPhoto = ItemPhoto(
              id: photo.id,
              path: path,
              caption: photo.caption,
              origin: photo.origin,
              createdAt: photo.createdAt,
              modifiedAt: photo.modifiedAt,
            );
          }
          result.add(itemPhoto);
          donePhotos++;
          onProgress?.call(
            BackupImportProgress(done: donePhotos, total: totalPhotos),
          );
        }
        return result;
      }

      final List<Anchor> anchors = <Anchor>[];
      for (final BackupAnchor anchor in catalog.anchors) {
        anchors.add(
          Anchor(
            id: anchor.id,
            name: anchor.name,
            description: anchor.description,
            nfcUid: anchor.nfcUid,
            neighborIds: anchor.neighborIds,
            photos: await materialize(
              EntityKind.anchor,
              anchor.id,
              anchor.name,
              anchor.photos,
            ),
            createdAt: anchor.createdAt,
            updatedAt: anchor.updatedAt,
          ),
        );
      }
      final List<Box> boxes = <Box>[];
      for (final BackupBox box in catalog.boxes) {
        boxes.add(
          Box(
            id: box.id,
            name: box.name,
            description: box.description,
            nfcUid: box.nfcUid,
            anchorId: box.anchorId,
            photos: await materialize(
              EntityKind.box,
              box.id,
              box.name,
              box.photos,
            ),
            createdAt: box.createdAt,
            updatedAt: box.updatedAt,
          ),
        );
      }
      final List<Item> items = <Item>[];
      for (final BackupItem item in catalog.items) {
        items.add(
          Item(
            id: item.id,
            name: item.name,
            description: item.description,
            boxId: item.boxId,
            anchorId: item.anchorId,
            tagIds: item.tagIds,
            photos: await materialize(
              EntityKind.item,
              item.id,
              item.name,
              item.photos,
            ),
            createdAt: item.createdAt,
            updatedAt: item.updatedAt,
          ),
        );
      }
      final List<TagType> tagTypes = <TagType>[
        for (final BackupTagType type in catalog.tagTypes)
          TagType(
            id: type.id,
            name: type.name,
            color: type.color,
            createdAt: type.createdAt,
            updatedAt: type.updatedAt,
          ),
      ];
      final List<Tag> tags = <Tag>[
        for (final BackupTag tag in catalog.tags)
          Tag(
            id: tag.id,
            tagTypeId: tag.tagTypeId,
            name: tag.name,
            createdAt: tag.createdAt,
            updatedAt: tag.updatedAt,
          ),
      ];

      // Связи чиним по тем же правилам, что и при загрузке из базы.
      final CatalogStore temp = CatalogStore(
        anchors: anchors,
        boxes: boxes,
        items: items,
        tagTypes: tagTypes,
        tags: tags,
      );
      final List<String> issues = temp.repairIntegrity();
      final CatalogData repaired = CatalogData(
        anchors: temp.anchors,
        boxes: temp.boxes,
        items: temp.items,
        tagTypes: temp.tagTypes,
        tags: temp.tags,
      );
      try {
        await store.replaceAll(repaired);
      } on Object catch (error) {
        throw BackupException(
          BackupErrorKind.writeFailed,
          details: error.toString(),
        );
      }
      committed = true;
      _deleteOldPrivatePhotos(
        before: before,
        after: repaired,
        dataRoot: dataRoot,
      );
      return BackupImportResult(
        anchorCount: repaired.anchors.length,
        boxCount: repaired.boxes.length,
        itemCount: repaired.items.length,
        photoCount: repaired.photoCount,
        repairs: issues.length,
      );
    } on BackupException {
      rethrow;
    } on ArchiveException catch (error) {
      throw BackupException(
        BackupErrorKind.damagedArchive,
        details: error.toString(),
      );
    } on FileSystemException catch (error) {
      throw BackupException(
        BackupErrorKind.readFailed,
        details: error.toString(),
      );
    } on Object catch (error) {
      throw BackupException(BackupErrorKind.unknown, details: error.toString());
    } finally {
      try {
        await input.close();
      } on Object {
        // Файл архива уже не нужен.
      }
      if (!committed) {
        await _cleanupFailedImport(writtenFiles, dataRoot);
      }
    }
  }

  /// Останавливает декодирование и переводит ошибку ZIP в [BackupException].
  Archive _decodeArchive(InputFileStream input) {
    try {
      return ZipDecoder().decodeStream(input, verify: true, throwOnError: true);
    } on ArchiveException catch (error) {
      throw BackupException(
        BackupErrorKind.damagedArchive,
        details: error.toString(),
      );
    } on Object catch (error) {
      throw BackupException(
        BackupErrorKind.damagedArchive,
        details: error.toString(),
      );
    }
  }

  /// Проверяет размеры до распаковки: центральный каталог ZIP уже содержит
  /// несжатые размеры, поэтому бомбы отсекаются без чтения содержимого.
  void _validateArchive(Archive archive) {
    int files = 0;
    int totalBytes = 0;
    for (final ArchiveFile entry in archive.files) {
      if (!entry.isFile) {
        continue;
      }
      files++;
      if (files > limits.maxEntries) {
        throw _limitExceeded('more than ${limits.maxEntries} files');
      }
      final int size = entry.size;
      if (size < 0) {
        throw _limitExceeded('negative size of ${entry.name}');
      }
      totalBytes += size;
      if (totalBytes > limits.maxTotalBytes) {
        throw _limitExceeded(
          'total size exceeds ${limits.maxTotalBytes} bytes',
        );
      }
      if (entry.name == 'data.json' && size > limits.maxDataBytes) {
        throw _limitExceeded('data.json size $size');
      }
      if (entry.name.startsWith('photos/') && size > limits.maxPhotoBytes) {
        throw _limitExceeded('photo ${entry.name} size $size');
      }
    }
  }

  BackupException _limitExceeded(String details) {
    return BackupException(
      BackupErrorKind.damagedArchive,
      details: 'archive limit exceeded: $details',
    );
  }

  Future<Uint8List?> _photoBytes(
    ItemPhoto photo,
    Future<Uint8List?> Function(ItemPhoto photo)? loadBytes,
  ) async {
    Uint8List? own = photo.bytes;
    if (own == null && photo.inDatabase && loadBytes != null) {
      own = await loadBytes(photo);
    }
    if (own != null && own.isNotEmpty) {
      return own;
    }
    final String? path = photo.path;
    if (path == null || path.trim().isEmpty) {
      return null;
    }
    try {
      final File file = File(path);
      if (!file.existsSync()) {
        return null;
      }
      return await file.readAsBytes();
    } on Object {
      return null;
    }
  }

  String _writeImportedPhoto({
    required EntityKind kind,
    required String entityId,
    required String entityName,
    required BackupPhoto photo,
    required Uint8List bytes,
    required Set<String> usedPaths,
    required List<String> writtenFiles,
  }) {
    final String extension = photoFileExtension(bytes);
    final Directory photosDir = Directory('$dataRoot/photos');
    try {
      photosDir.createSync(recursive: true);
    } on Object catch (error) {
      throw BackupException(
        BackupErrorKind.writeFailed,
        details: error.toString(),
      );
    }
    final String baseName = photoFileName(
      kind: kind,
      entityId: entityId,
      entityName: entityName,
      photoId: photo.id,
      extension: extension,
    );
    String path = '${photosDir.path}/$baseName';
    int attempt = 1;
    while (usedPaths.contains(path) || File(path).existsSync()) {
      attempt++;
      path = '${photosDir.path}/${withFileNameSuffix(baseName, attempt)}';
    }
    usedPaths.add(path);
    final File temp = File('$path.tmp');
    try {
      temp.writeAsBytesSync(bytes, flush: true);
      final DateTime? date = photo.modifiedAt ?? photo.createdAt;
      if (date != null) {
        temp.setLastModifiedSync(date);
      }
      if (File(path).existsSync()) {
        File(path).deleteSync();
      }
      temp.renameSync(path);
    } on Object catch (error) {
      try {
        if (temp.existsSync()) {
          temp.deleteSync();
        }
      } on Object {
        // Временный файл не критичен.
      }
      throw BackupException(
        BackupErrorKind.writeFailed,
        details: error.toString(),
      );
    }
    writtenFiles.add(path);
    return path;
  }

  static ArchiveFile? _findFile(Archive archive, String name) {
    for (final ArchiveFile entry in archive.files) {
      if (entry.isFile && entry.name == name) {
        return entry;
      }
    }
    return null;
  }

  static Future<void> _closeEntry(ArchiveFile entry) async {
    try {
      await entry.close();
    } on Object {
      // Освобождение памяти не должно валить импорт или проверку.
    }
  }

  static Iterable<BackupPhoto> _allPhotos(BackupCatalog catalog) sync* {
    for (final BackupAnchor anchor in catalog.anchors) {
      yield* anchor.photos;
    }
    for (final BackupBox box in catalog.boxes) {
      yield* box.photos;
    }
    for (final BackupItem item in catalog.items) {
      yield* item.photos;
    }
  }

  static void _deleteOldPrivatePhotos({
    required CatalogData before,
    required CatalogData after,
    required String dataRoot,
  }) {
    final String root = dataRoot
        .replaceAll('\\', '/')
        .replaceAll(RegExp(r'/+$'), '');
    final String prefix = '$root/photos/';
    final Set<String> newPaths = <String>{
      for (final Entity entity in <Entity>[
        ...after.anchors,
        ...after.boxes,
        ...after.items,
      ])
        for (final ItemPhoto photo in entity.photos)
          if (photo.path != null) photo.path!.replaceAll('\\', '/'),
    };
    for (final Entity entity in <Entity>[
      ...before.anchors,
      ...before.boxes,
      ...before.items,
    ]) {
      for (final ItemPhoto photo in entity.photos) {
        final String? path = photo.path;
        if (path == null) {
          continue;
        }
        final String normalized = path.replaceAll('\\', '/');
        if (!normalized.startsWith(prefix) || newPaths.contains(normalized)) {
          continue;
        }
        try {
          final File file = File(path);
          if (file.existsSync()) {
            file.deleteSync();
          }
        } on Object {
          // Старый файл мог остаться; каталог уже заменён.
        }
      }
    }
  }

  static void _deleteFiles(List<String> paths) {
    for (final String path in paths) {
      try {
        final File file = File(path);
        if (file.existsSync()) {
          file.deleteSync();
        }
      } on Object {
        // Недописанные файлы не должны скрывать исходную ошибку.
      }
    }
  }

  /// Повторяет уборку: на Windows свежий файл может быть кратко занят
  /// антивирусом, и первое удаление не проходит.
  static Future<void> _cleanupFailedImport(
    List<String> paths,
    String dataRoot,
  ) async {
    List<String> remaining = List<String>.of(paths);
    for (int attempt = 0; attempt < 8; attempt++) {
      _deleteFiles(remaining);
      _deleteTemporaryPhotos(dataRoot);
      remaining = <String>[
        for (final String path in remaining)
          if (File(path).existsSync()) path,
      ];
      if (remaining.isEmpty && !_hasTemporaryPhotos(dataRoot)) {
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  static bool _hasTemporaryPhotos(String dataRoot) {
    try {
      final Directory photos = Directory('$dataRoot/photos');
      if (!photos.existsSync()) {
        return false;
      }
      for (final FileSystemEntity entity in photos.listSync()) {
        if (entity is File && entity.path.toLowerCase().endsWith('.tmp')) {
          return true;
        }
      }
    } on Object {
      return false;
    }
    return false;
  }

  /// Убирает временные файлы несостоявшегося импорта из приватной `photos/`.
  static void _deleteTemporaryPhotos(String dataRoot) {
    try {
      final Directory photos = Directory('$dataRoot/photos');
      if (!photos.existsSync()) {
        return;
      }
      for (final FileSystemEntity entity in photos.listSync()) {
        if (entity is File && entity.path.toLowerCase().endsWith('.tmp')) {
          try {
            entity.deleteSync();
          } on Object {
            // Файл мог остаться заблокированным; его уберёт следующий импорт.
          }
        }
      }
    } on Object {
      // Каталог недоступен — исходная ошибка импорта важнее.
    }
  }
}
