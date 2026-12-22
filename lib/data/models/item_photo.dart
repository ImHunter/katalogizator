import 'package:flutter/foundation.dart';

/// Откуда пришла фотография.
enum PhotoOrigin { camera, gallery }

/// Фотография сущности.
///
/// Адресуется идентификатором. Изображение лежит либо в файле ([path]),
/// либо в базе ([bytes]) — ровно одно из двух. Путь необязателен и не
/// является ключом.
@immutable
class ItemPhoto {
  const ItemPhoto({
    required this.id,
    this.path,
    this.bytes,
    bool? inDatabase,
    this.caption = '',
    this.origin = PhotoOrigin.gallery,
    this.sourcePath,
    this.createdAt,
    this.modifiedAt,
  }) : inDatabase = inDatabase ?? (bytes != null);

  /// Внутренний идентификатор: по нему правят и удаляют.
  final String id;

  /// Путь к файлу; `null`, если изображение хранится в базе.
  final String? path;

  /// Байты изображения; `null` для файла или ещё не загруженного фото из базы.
  final Uint8List? bytes;

  /// Фото лежит в базе, даже если байты ещё не загружены в память.
  final bool inDatabase;

  /// Необязательная подпись: «чек», «вид сбоку».
  final String caption;

  /// Как получено фото.
  final PhotoOrigin origin;

  /// Откуда загрузили: исходный путь в галерее.
  final String? sourcePath;

  /// Дата создания изображения, если известна.
  final DateTime? createdAt;

  /// Дата изменения изображения.
  final DateTime? modifiedAt;

  /// Изображение лежит в базе, а не в файле.
  bool get isInDatabase => inDatabase;

  ItemPhoto copyWith({
    String? path,
    Uint8List? bytes,
    bool? inDatabase,
    String? caption,
    PhotoOrigin? origin,
    String? sourcePath,
    DateTime? createdAt,
    DateTime? modifiedAt,
    bool clearPath = false,
    bool clearBytes = false,
  }) {
    final Uint8List? nextBytes = clearBytes ? null : (bytes ?? this.bytes);
    final bool nextInDatabase =
        inDatabase ??
        (bytes != null ? true : (clearBytes ? false : this.inDatabase));
    return ItemPhoto(
      id: id,
      path: clearPath ? null : (path ?? this.path),
      bytes: nextBytes,
      inDatabase: nextInDatabase,
      caption: caption ?? this.caption,
      origin: origin ?? this.origin,
      sourcePath: sourcePath ?? this.sourcePath,
      createdAt: createdAt ?? this.createdAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ItemPhoto &&
      other.id == id &&
      other.path == path &&
      other.caption == caption &&
      other.origin == origin &&
      other.sourcePath == sourcePath &&
      other.modifiedAt == modifiedAt &&
      other.inDatabase == inDatabase &&
      other.bytes == bytes;

  @override
  int get hashCode => Object.hash(
    id,
    path,
    caption,
    origin,
    sourcePath,
    modifiedAt,
    inDatabase,
    bytes,
  );
}
