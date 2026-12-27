import 'dart:typed_data';

import '../db/catalog_persistence.dart';
import '../models/anchor.dart';
import '../models/box.dart';
import '../models/item.dart';
import '../models/item_photo.dart';
import '../models/tag.dart';
import '../models/tag_type.dart';

/// Версия формата `data.json` в резервной копии.
const int kBackupFormatVersion = 1;

/// Метка формата в корне `data.json`.
const String kBackupFormatName = 'katalogizator-backup';

/// Расширение файла резервной копии без точки.
const String kBackupFileExtension = 'asl';

/// Сигнальный файл внутри архива: без него резервная копия не принимается.
const String kBackupMarkerFileName = 'antresol-backup.marker';

/// Постоянное содержимое сигнального файла.
const String kBackupMarkerContent = 'antresol-backup';

/// Имя файла архива по времени: `antresol-2026-12-19_1830.asl`.
String backupFileName(DateTime moment) {
  String two(int value) => value.toString().padLeft(2, '0');
  return 'antresol-${moment.year}-${two(moment.month)}-${two(moment.day)}'
      '_${two(moment.hour)}${two(moment.minute)}.$kBackupFileExtension';
}

/// Есть ли у файла расширение резервной копии (без учёта регистра).
bool hasBackupFileExtension(String path) {
  final String name = path.replaceAll('\\', '/').split('/').last;
  final int dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) {
    return false;
  }
  return name.substring(dot + 1).toLowerCase() == kBackupFileExtension;
}

/// Причина, по которой операция с резервной копией не удалась.
enum BackupErrorKind {
  damagedArchive,
  unsupportedVersion,
  invalidData,
  wrongExtension,
  markerMissing,
  photoMissing,
  photoEncode,
  readFailed,
  writeFailed,
  saveCancelled,
  saveFailed,
  folderUnavailable,
  fileMissing,
  unknown,
}

/// Ошибка резервной копии, которую интерфейс переводит в понятный текст.
class BackupException implements Exception {
  const BackupException(this.kind, {this.details});

  final BackupErrorKind kind;

  /// Техническая подробность для отладки; пользователю не показывается.
  final String? details;

  @override
  String toString() =>
      'BackupException(${kind.name}${details == null ? '' : ': $details'})';
}

/// Описание фотографии внутри архива (без байтов).
class BackupPhoto {
  const BackupPhoto({
    required this.id,
    required this.file,
    required this.caption,
    required this.origin,
    required this.createdAt,
    required this.modifiedAt,
  });

  final String id;

  /// Путь файла внутри ZIP, например `photos/photo-1.webp`.
  final String file;
  final String caption;
  final PhotoOrigin origin;
  final DateTime? createdAt;
  final DateTime? modifiedAt;
}

class BackupAnchor {
  const BackupAnchor({
    required this.id,
    required this.name,
    required this.description,
    required this.nfcUid,
    required this.neighborIds,
    required this.photos,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String description;
  final String? nfcUid;
  final List<String> neighborIds;
  final List<BackupPhoto> photos;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class BackupBox {
  const BackupBox({
    required this.id,
    required this.name,
    required this.description,
    required this.nfcUid,
    required this.anchorId,
    required this.photos,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String description;
  final String? nfcUid;
  final String? anchorId;
  final List<BackupPhoto> photos;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class BackupItem {
  const BackupItem({
    required this.id,
    required this.name,
    required this.description,
    required this.boxId,
    required this.anchorId,
    required this.tagIds,
    required this.photos,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String description;
  final String? boxId;
  final String? anchorId;
  final List<String> tagIds;
  final List<BackupPhoto> photos;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class BackupTagType {
  const BackupTagType({
    required this.id,
    required this.name,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final int color;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class BackupTag {
  const BackupTag({
    required this.id,
    required this.tagTypeId,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String tagTypeId;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// Разобранное содержимое резервной копии до переноса фотографий.
class BackupCatalog {
  const BackupCatalog({
    required this.archivePath,
    this.exportedAt,
    required this.anchors,
    required this.boxes,
    required this.items,
    required this.tagTypes,
    required this.tags,
  });

  /// Откуда прочитан каталог; нужен, чтобы затем достать фото из ZIP.
  final String archivePath;
  /// Когда была создана резервная копия (поле `exportedAt` из `data.json`).
  final DateTime? exportedAt;
  final List<BackupAnchor> anchors;
  final List<BackupBox> boxes;
  final List<BackupItem> items;
  final List<BackupTagType> tagTypes;
  final List<BackupTag> tags;

  int get anchorCount => anchors.length;
  int get boxCount => boxes.length;
  int get itemCount => items.length;
  int get photoCount {
    int count = 0;
    for (final BackupAnchor anchor in anchors) {
      count += anchor.photos.length;
    }
    for (final BackupBox box in boxes) {
      count += box.photos.length;
    }
    for (final BackupItem item in items) {
      count += item.photos.length;
    }
    return count;
  }
}

/// Собирает `data.json`: в фото попадают только те, для которых есть файл.
Map<String, Object?> encodeBackupCatalog(
  CatalogData data,
  Map<String, String> photoFiles, {
  DateTime? exportedAt,
}) {
  List<Map<String, Object?>> photosJson(List<ItemPhoto> photos) {
    return <Map<String, Object?>>[
      for (final ItemPhoto photo in photos)
        if (photoFiles.containsKey(photo.id))
          <String, Object?>{
            'id': photo.id,
            'file': photoFiles[photo.id],
            'caption': photo.caption,
            'origin': photo.origin.name,
            'createdAt': photo.createdAt?.toUtc().toIso8601String(),
            'modifiedAt': photo.modifiedAt?.toUtc().toIso8601String(),
          },
    ];
  }

  String date(DateTime value) => value.toUtc().toIso8601String();

  return <String, Object?>{
    'format': kBackupFormatName,
    'formatVersion': kBackupFormatVersion,
    'exportedAt': (exportedAt ?? DateTime.now()).toUtc().toIso8601String(),
    'anchors': <Map<String, Object?>>[
      for (final Anchor anchor in data.anchors)
        <String, Object?>{
          'id': anchor.id,
          'name': anchor.name,
          'description': anchor.description,
          'nfcUid': anchor.nfcUid,
          'neighborIds': anchor.neighborIds,
          'createdAt': date(anchor.createdAt),
          'updatedAt': date(anchor.updatedAt),
          'photos': photosJson(anchor.photos),
        },
    ],
    'boxes': <Map<String, Object?>>[
      for (final Box box in data.boxes)
        <String, Object?>{
          'id': box.id,
          'name': box.name,
          'description': box.description,
          'nfcUid': box.nfcUid,
          'anchorId': box.anchorId,
          'createdAt': date(box.createdAt),
          'updatedAt': date(box.updatedAt),
          'photos': photosJson(box.photos),
        },
    ],
    'items': <Map<String, Object?>>[
      for (final Item item in data.items)
        <String, Object?>{
          'id': item.id,
          'name': item.name,
          'description': item.description,
          'boxId': item.boxId,
          'anchorId': item.anchorId,
          'tagIds': item.tagIds,
          'createdAt': date(item.createdAt),
          'updatedAt': date(item.updatedAt),
          'photos': photosJson(item.photos),
        },
    ],
    'tagTypes': <Map<String, Object?>>[
      for (final TagType type in data.tagTypes)
        <String, Object?>{
          'id': type.id,
          'name': type.name,
          'color': type.color,
          'createdAt': date(type.createdAt),
          'updatedAt': date(type.updatedAt),
        },
    ],
    'tags': <Map<String, Object?>>[
      for (final Tag tag in data.tags)
        <String, Object?>{
          'id': tag.id,
          'tagTypeId': tag.tagTypeId,
          'name': tag.name,
          'createdAt': date(tag.createdAt),
          'updatedAt': date(tag.updatedAt),
        },
    ],
  };
}

/// Разбирает и проверяет `data.json`. Битые ссылки между сущностями здесь не
/// чинятся — это делает импорт по правилам модели.
BackupCatalog decodeBackupCatalog(Object? json, {required String archivePath}) {
  if (json is! Map<String, Object?>) {
    throw _invalid('корень data.json не объект');
  }
  if (json['format'] != kBackupFormatName) {
    throw _invalid('неизвестный формат');
  }
  final Object? version = json['formatVersion'];
  if (version is! int) {
    throw _invalid('нет версии формата');
  }
  if (version != kBackupFormatVersion) {
    throw const BackupException(BackupErrorKind.unsupportedVersion);
  }

  final Set<String> entityIds = <String>{};
  final Set<String> photoIds = <String>{};
  final Set<String> photoFiles = <String>{};

  List<BackupPhoto> photosOf(Map<String, Object?> map) {
    return <BackupPhoto>[
      for (final Object? raw in _list(map['photos'], 'photos'))
        _decodePhoto(_map(raw, 'photo'), photoIds, photoFiles),
    ];
  }

  final List<BackupAnchor> anchors = <BackupAnchor>[];
  for (final Object? raw in _list(json['anchors'], 'anchors')) {
    final Map<String, Object?> map = _map(raw, 'anchor');
    anchors.add(
      BackupAnchor(
        id: _uniqueId(map, entityIds, 'anchor'),
        name: _string(map, 'name'),
        description: _string(map, 'description', fallback: ''),
        nfcUid: _nullableString(map, 'nfcUid'),
        neighborIds: _stringList(map, 'neighborIds'),
        photos: photosOf(map),
        createdAt: _date(map, 'createdAt'),
        updatedAt: _date(map, 'updatedAt'),
      ),
    );
  }

  final List<BackupBox> boxes = <BackupBox>[];
  for (final Object? raw in _list(json['boxes'], 'boxes')) {
    final Map<String, Object?> map = _map(raw, 'box');
    boxes.add(
      BackupBox(
        id: _uniqueId(map, entityIds, 'box'),
        name: _string(map, 'name'),
        description: _string(map, 'description', fallback: ''),
        nfcUid: _nullableString(map, 'nfcUid'),
        anchorId: _nullableString(map, 'anchorId'),
        photos: photosOf(map),
        createdAt: _date(map, 'createdAt'),
        updatedAt: _date(map, 'updatedAt'),
      ),
    );
  }

  final List<BackupItem> items = <BackupItem>[];
  for (final Object? raw in _list(json['items'], 'items')) {
    final Map<String, Object?> map = _map(raw, 'item');
    items.add(
      BackupItem(
        id: _uniqueId(map, entityIds, 'item'),
        name: _string(map, 'name'),
        description: _string(map, 'description', fallback: ''),
        boxId: _nullableString(map, 'boxId'),
        anchorId: _nullableString(map, 'anchorId'),
        tagIds: _stringList(map, 'tagIds'),
        photos: photosOf(map),
        createdAt: _date(map, 'createdAt'),
        updatedAt: _date(map, 'updatedAt'),
      ),
    );
  }

  final Set<String> tagTypeIds = <String>{};
  final List<BackupTagType> tagTypes = <BackupTagType>[];
  for (final Object? raw in _list(json['tagTypes'], 'tagTypes')) {
    final Map<String, Object?> map = _map(raw, 'tagType');
    final int color = _int(map, 'color');
    if (color < 0 || color > 0xFFFFFFFF) {
      throw _invalid('цвет вида тегов вне диапазона');
    }
    tagTypes.add(
      BackupTagType(
        id: _uniqueId(map, tagTypeIds, 'tagType'),
        name: _string(map, 'name'),
        color: color,
        createdAt: _date(map, 'createdAt'),
        updatedAt: _date(map, 'updatedAt'),
      ),
    );
  }

  final Set<String> tagIds = <String>{};
  final List<BackupTag> tags = <BackupTag>[];
  for (final Object? raw in _list(json['tags'], 'tags')) {
    final Map<String, Object?> map = _map(raw, 'tag');
    tags.add(
      BackupTag(
        id: _uniqueId(map, tagIds, 'tag'),
        tagTypeId: _string(map, 'tagTypeId'),
        name: _string(map, 'name'),
        createdAt: _date(map, 'createdAt'),
        updatedAt: _date(map, 'updatedAt'),
      ),
    );
  }

  return BackupCatalog(
    archivePath: archivePath,
    exportedAt: _nullableDate(json, 'exportedAt'),
    anchors: anchors,
    boxes: boxes,
    items: items,
    tagTypes: tagTypes,
    tags: tags,
  );
}

/// Формат изображения по первым байтам: `webp`, `png`, `jpg`, `gif` или `bin`.
String photoFileExtension(Uint8List bytes) {
  bool startsWith(List<int> prefix, [int offset = 0]) {
    if (bytes.length < offset + prefix.length) {
      return false;
    }
    for (int i = 0; i < prefix.length; i++) {
      if (bytes[offset + i] != prefix[i]) {
        return false;
      }
    }
    return true;
  }

  if (bytes.length >= 12 &&
      startsWith(<int>[0x52, 0x49, 0x46, 0x46]) &&
      startsWith(<int>[0x57, 0x45, 0x42, 0x50], 8)) {
    return 'webp';
  }
  if (startsWith(<int>[0x89, 0x50, 0x4E, 0x47])) {
    return 'png';
  }
  if (startsWith(<int>[0xFF, 0xD8, 0xFF])) {
    return 'jpg';
  }
  if (startsWith(<int>[0x47, 0x49, 0x46, 0x38])) {
    return 'gif';
  }
  return 'bin';
}

BackupPhoto _decodePhoto(
  Map<String, Object?> map,
  Set<String> photoIds,
  Set<String> photoFiles,
) {
  final String id = _uniqueId(map, photoIds, 'photo');
  final String file = _string(map, 'file');
  if (!_isSafePhotoFile(file)) {
    throw _invalid('недопустимый путь фото в архиве');
  }
  if (!photoFiles.add(file)) {
    throw _invalid('один файл фото указан дважды');
  }
  final String originName = _string(map, 'origin');
  final PhotoOrigin? origin = switch (originName) {
    'camera' => PhotoOrigin.camera,
    'gallery' => PhotoOrigin.gallery,
    _ => null,
  };
  if (origin == null) {
    throw _invalid('неизвестный источник фото');
  }
  return BackupPhoto(
    id: id,
    file: file,
    caption: _string(map, 'caption', fallback: ''),
    origin: origin,
    createdAt: _nullableDate(map, 'createdAt'),
    modifiedAt: _nullableDate(map, 'modifiedAt'),
  );
}

bool _isSafePhotoFile(String file) {
  if (!file.startsWith('photos/')) {
    return false;
  }
  final String name = file.substring('photos/'.length);
  if (name.isEmpty || name == '.' || name == '..' || name.contains('..')) {
    return false;
  }
  return RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(name);
}

final RegExp _idPattern = RegExp(r'^[A-Za-z0-9_-]+$');

String _uniqueId(Map<String, Object?> map, Set<String> seen, String what) {
  final String id = _string(map, 'id');
  if (!_idPattern.hasMatch(id)) {
    throw _invalid('недопустимый id у $what');
  }
  if (!seen.add(id)) {
    throw _invalid('повторяющийся id у $what');
  }
  return id;
}

Map<String, Object?> _map(Object? value, String what) {
  if (value is! Map<String, Object?>) {
    throw _invalid('$what: ожидался объект');
  }
  return value;
}

List<Object?> _list(Object? value, String what) {
  if (value is! List) {
    throw _invalid('$what: ожидался список');
  }
  return value.cast<Object?>();
}

String _string(Map<String, Object?> map, String key, {String? fallback}) {
  final Object? value = map[key];
  if (value == null && fallback != null) {
    return fallback;
  }
  if (value is! String) {
    throw _invalid('поле $key должно быть строкой');
  }
  if (fallback == null && value.isEmpty) {
    throw _invalid('поле $key не может быть пустым');
  }
  return value;
}

String? _nullableString(Map<String, Object?> map, String key) {
  final Object? value = map[key];
  if (value == null) {
    return null;
  }
  if (value is! String) {
    throw _invalid('поле $key должно быть строкой или null');
  }
  return value;
}

int _int(Map<String, Object?> map, String key) {
  final Object? value = map[key];
  if (value is! int) {
    throw _invalid('поле $key должно быть целым числом');
  }
  return value;
}

List<String> _stringList(Map<String, Object?> map, String key) {
  final List<String> result = <String>[];
  for (final Object? value in _list(map[key], key)) {
    if (value is! String) {
      throw _invalid('поле $key должно содержать строки');
    }
    result.add(value);
  }
  return result;
}

DateTime _date(Map<String, Object?> map, String key) {
  final DateTime? parsed = DateTime.tryParse(_string(map, key));
  if (parsed == null) {
    throw _invalid('поле $key должно быть датой');
  }
  return parsed.toLocal();
}

DateTime? _nullableDate(Map<String, Object?> map, String key) {
  final Object? value = map[key];
  if (value == null) {
    return null;
  }
  if (value is! String) {
    throw _invalid('поле $key должно быть датой или null');
  }
  final DateTime? parsed = DateTime.tryParse(value);
  if (parsed == null) {
    throw _invalid('поле $key должно быть датой или null');
  }
  return parsed.toLocal();
}

BackupException _invalid(String details) =>
    BackupException(BackupErrorKind.invalidData, details: details);
