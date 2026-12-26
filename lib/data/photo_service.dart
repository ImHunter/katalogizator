import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../core/settings/settings_storage.dart';
import 'models/item_photo.dart';
import 'webp_info.dart';

/// Откуда берём снимок.
enum PhotoSource { camera, gallery }

/// Готовое к сохранению фото: либо файл, либо байты.
@immutable
class PhotoDraft {
  const PhotoDraft({
    this.path,
    this.bytes,
    required this.origin,
    this.sourcePath,
    this.createdAt,
    this.modifiedAt,
  });

  final String? path;
  final Uint8List? bytes;
  final PhotoOrigin origin;
  final String? sourcePath;
  final DateTime? createdAt;
  final DateTime? modifiedAt;
}

/// Выбор файла: камера или галерея. Отдельный интерфейс — ради тестов.
abstract class PhotoPicker {
  Future<String?> pick(PhotoSource source);
}

/// Настоящий выбор через `image_picker`.
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> pick(PhotoSource source) async {
    final XFile? file = await _picker.pickImage(
      source: source == PhotoSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
    );
    return file?.path;
  }
}

/// Обработка выбранного файла: сжатие в базу или путь в файловой системе.
abstract class PhotoProcessor {
  Future<PhotoDraft> process(
    String sourcePath, {
    required PhotoSource source,
    required PhotoStorageMode mode,
  });
}

/// Сжимает изображение для режима «в базе»: WebP 1024 px q80.
///
/// Перекодирование заодно снимает EXIF вместе с GPS. Если сжатие не
/// получилось, берём исходные байты.
Future<Uint8List> encodePhotoForDatabase(String sourcePath) async {
  final File file = File(sourcePath);
  return await FlutterImageCompress.compressWithFile(
        sourcePath,
        minWidth: 1024,
        minHeight: 1024,
        quality: 80,
        format: CompressFormat.webp,
      ) ??
      await file.readAsBytes();
}

/// Сжимает изображение из байтов для режима «в базе»: WebP 1024 px q80.
///
/// Нужно импорту резервной копии: фото приходит из архива байтами, а не
/// файлом. WebP, который уже укладывается в 1024 px, не перекодируется:
/// иначе каждое восстановление копии ухудшало бы качество. Если сжатие не
/// получилось, берём исходные байты — как и при обработке файла.
///
/// [compress] подменяется в тестах; по умолчанию используется
/// `FlutterImageCompress`.
Future<Uint8List> encodePhotoBytesForDatabase(
  Uint8List bytes, {
  Future<Uint8List> Function(Uint8List bytes)? compress,
}) async {
  if (isDatabaseReadyWebp(bytes)) {
    return bytes;
  }
  try {
    final Uint8List encoded =
        await (compress ?? _compressPhotoBytesForDatabase)(bytes);
    if (encoded.isNotEmpty) {
      return encoded;
    }
  } on Object {
    // Сжатие не удалось — сохраняем исходные байты.
  }
  return bytes;
}

Future<Uint8List> _compressPhotoBytesForDatabase(Uint8List bytes) {
  return FlutterImageCompress.compressWithList(
    bytes,
    minWidth: 1024,
    minHeight: 1024,
    quality: 80,
    format: CompressFormat.webp,
  );
}

/// Настоящая обработка: WebP 1024 px для базы, копия снимка камеры для файлов.
class DefaultPhotoProcessor implements PhotoProcessor {
  DefaultPhotoProcessor({this.dataRoot});

  /// Папка данных приложения; `null` — берём документы через path_provider.
  final String? dataRoot;

  @override
  Future<PhotoDraft> process(
    String sourcePath, {
    required PhotoSource source,
    required PhotoStorageMode mode,
  }) async {
    final File file = File(sourcePath);
    final DateTime modified = (await file.stat()).modified;
    final PhotoOrigin origin = source == PhotoSource.camera
        ? PhotoOrigin.camera
        : PhotoOrigin.gallery;
    if (mode == PhotoStorageMode.database) {
      // Перекодирование заодно снимает EXIF вместе с GPS.
      final Uint8List bytes = await encodePhotoForDatabase(sourcePath);
      return PhotoDraft(
        bytes: bytes,
        origin: origin,
        sourcePath: source == PhotoSource.gallery ? sourcePath : null,
        createdAt: modified,
        modifiedAt: modified,
      );
    }
    if (source == PhotoSource.camera) {
      // Снимок камеры живёт во временном файле — копируем к себе.
      final String documents =
          dataRoot ?? (await getApplicationDocumentsDirectory()).path;
      final Directory photos = Directory('$documents/photos')
        ..createSync(recursive: true);
      final String name = sourcePath.split(Platform.pathSeparator).last;
      final String copyPath =
          '${photos.path}/${DateTime.now().microsecondsSinceEpoch}_$name';
      await file.copy(copyPath);
      return PhotoDraft(
        path: copyPath,
        origin: origin,
        createdAt: modified,
        modifiedAt: modified,
      );
    }
    return PhotoDraft(
      path: sourcePath,
      origin: origin,
      sourcePath: sourcePath,
      createdAt: modified,
      modifiedAt: modified,
    );
  }
}

/// Конвейер фото: выбрать источник и подготовить изображение к хранению.
class PhotoService {
  PhotoService({
    PhotoPicker? picker,
    PhotoProcessor? processor,
    String? dataRoot,
  }) : _picker = picker ?? ImagePickerPhotoPicker(),
       _processor = processor ?? DefaultPhotoProcessor(dataRoot: dataRoot);

  final PhotoPicker _picker;
  final PhotoProcessor _processor;

  Future<PhotoDraft?> pick(
    PhotoSource source, {
    required PhotoStorageMode mode,
  }) async {
    final String? path = await _picker.pick(source);
    if (path == null || path.isEmpty) {
      return null;
    }
    return _processor.process(path, source: source, mode: mode);
  }
}
