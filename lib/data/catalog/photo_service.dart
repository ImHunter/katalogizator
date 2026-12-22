part of '../catalog_store.dart';

/// Операции с фотографиями сущностей каталога.
///
/// Работает с состоянием [CatalogStore] через общую библиотеку: так сервис
/// видит списки и отмену действий, не публикуя их наружу.
class CatalogPhotoService {
  CatalogPhotoService(this._store);

  final CatalogStore _store;
  final Map<String, Uint8List> _photoBytesCache = <String, Uint8List>{};

  /// Сбрасывает кэш байтов при загрузке или замене всего каталога.
  void clearCache() => _photoBytesCache.clear();

  /// Возвращает байты фотографии из памяти или подгружает их из базы.
  ///
  /// Фото в базе загружаются лениво: метаданные доступны сразу, а blob
  /// читается при первом показе, экспорте или конвертации.
  Future<Uint8List?> photoBytes(ItemPhoto photo) async {
    final Uint8List? own = photo.bytes;
    if (own != null) {
      return own;
    }
    if (!photo.inDatabase) {
      return null;
    }
    final Uint8List? cached = _photoBytesCache[photo.id];
    if (cached != null) {
      return cached;
    }
    final CatalogPersistence? persistence = _store._persistence;
    if (persistence == null) {
      return null;
    }
    final Uint8List? loaded = await persistence.loadPhotoBytes(photo.id);
    if (loaded != null) {
      _photoBytesCache[photo.id] = loaded;
    }
    return loaded;
  }

  /// Подгружает байты ленивых фото, чтобы отмена удаления их сохранила.
  Future<void> hydratePhotos(Entity entity) async {
    if (!entity.photos.any(
      (ItemPhoto photo) => photo.bytes == null && photo.inDatabase,
    )) {
      return;
    }
    final List<ItemPhoto> photos = <ItemPhoto>[];
    for (final ItemPhoto photo in entity.photos) {
      if (photo.bytes != null || !photo.inDatabase) {
        photos.add(photo);
        continue;
      }
      final Uint8List? bytes = await photoBytes(photo);
      photos.add(bytes == null ? photo : photo.copyWith(bytes: bytes));
    }
    _store._replaceEntity(
      _withPhotosKeepingUpdatedAt(entity, List<ItemPhoto>.unmodifiable(photos)),
    );
  }

  Entity _withPhotosKeepingUpdatedAt(Entity entity, List<ItemPhoto> photos) {
    if (entity is Anchor) {
      return entity.copyWith(photos: photos, updatedAt: entity.updatedAt);
    }
    if (entity is Box) {
      return entity.copyWith(photos: photos, updatedAt: entity.updatedAt);
    }
    if (entity is Item) {
      return entity.copyWith(photos: photos, updatedAt: entity.updatedAt);
    }
    throw StateError('Сущность ${entity.id} не найдена');
  }

  bool _isPhotoPathTaken(String path, {String? exceptPhotoId}) {
    bool taken(Iterable<Entity> entities) => entities.any(
      (Entity e) => e.photos.any(
        (ItemPhoto p) => p.id != exceptPhotoId && p.path == path,
      ),
    );
    return taken(_store._anchors) ||
        taken(_store._boxes) ||
        taken(_store._items);
  }

  /// Добавляет фотографию в конец. Первое фото становится главным.
  ///
  /// Изображение задаётся либо путём к файлу, либо байтами — ровно одним.
  ItemPhoto addPhoto(
    String entityId, {
    String? path,
    Uint8List? bytes,
    String caption = '',
    PhotoOrigin origin = PhotoOrigin.gallery,
    String? sourcePath,
    DateTime? createdAt,
    DateTime? modifiedAt,
  }) {
    final Entity entity = _store._requireEntity(entityId);
    final String? cleanPath = _requirePhotoSource(path: path, bytes: bytes);
    final ItemPhoto photo = ItemPhoto(
      id: _store._newId('photo'),
      path: cleanPath,
      bytes: bytes,
      caption: caption.trim(),
      origin: origin,
      sourcePath: sourcePath,
      createdAt: createdAt,
      modifiedAt: modifiedAt,
    );
    final List<ItemPhoto> photos = <ItemPhoto>[...entity.photos, photo];
    _store._replaceEntity(
      entity.withPhotos(List<ItemPhoto>.unmodifiable(photos)),
    );
    _store.notifyListeners();
    return photo;
  }

  /// Заменяет содержимое фотографии на месте: позиция и подпись сохраняются.
  void replacePhoto(
    String entityId,
    String photoId, {
    String? path,
    Uint8List? bytes,
    PhotoOrigin? origin,
    String? sourcePath,
    DateTime? createdAt,
    DateTime? modifiedAt,
  }) {
    final Entity entity = _store._requireEntity(entityId);
    final int index = entity.photos.indexWhere(
      (ItemPhoto p) => p.id == photoId,
    );
    if (index == -1) {
      throw StateError('Фотография не найдена');
    }
    final String? cleanPath = _requirePhotoSource(path: path, bytes: bytes);
    final ItemPhoto old = entity.photos[index];
    final ItemPhoto updated = ItemPhoto(
      id: old.id,
      path: cleanPath,
      bytes: bytes,
      caption: old.caption,
      origin: origin ?? old.origin,
      sourcePath: sourcePath ?? old.sourcePath,
      createdAt: createdAt ?? old.createdAt,
      modifiedAt: modifiedAt ?? old.modifiedAt,
    );
    final List<ItemPhoto> photos = List<ItemPhoto>.of(entity.photos);
    photos[index] = updated;
    _photoBytesCache.remove(photoId);
    _store._replaceEntity(
      entity.withPhotos(List<ItemPhoto>.unmodifiable(photos)),
    );
    _store.notifyListeners();
  }

  /// Проверяет, что задан ровно один источник изображения, и что путь свободен.
  String? _requirePhotoSource({String? path, Uint8List? bytes}) {
    final bool hasPath = path != null && path.trim().isNotEmpty;
    final bool hasBytes = bytes != null && bytes.isNotEmpty;
    if (hasPath == hasBytes) {
      throw StateError('Нужно задать либо путь, либо байты фотографии');
    }
    if (!hasPath) {
      return null;
    }
    final String cleanPath = path.trim();
    if (_isPhotoPathTaken(cleanPath)) {
      throw StateError('Этот файл уже используется другой сущностью');
    }
    return cleanPath;
  }

  /// Меняет текстовое описание фотографии.
  void updatePhotoCaption(String entityId, String photoId, String caption) {
    final Entity entity = _store._requireEntity(entityId);
    final List<ItemPhoto> photos = entity.photos
        .map(
          (ItemPhoto p) =>
              p.id == photoId ? p.copyWith(caption: caption.trim()) : p,
        )
        .toList(growable: false);
    _store._replaceEntity(
      entity.withPhotos(List<ItemPhoto>.unmodifiable(photos)),
    );
    _store.notifyListeners();
  }

  /// Заменяет фотографии сразу у нескольких сущностей и сохраняет каталог
  /// одним снимком. Нужно массовой конвертации (FR-40).
  void replaceEntityPhotos(Map<String, List<ItemPhoto>> photosByEntity) {
    if (photosByEntity.isEmpty) {
      return;
    }
    _photoBytesCache.clear();
    final List<MapEntry<Entity, List<ItemPhoto>>> pending =
        <MapEntry<Entity, List<ItemPhoto>>>[];
    for (final MapEntry<String, List<ItemPhoto>> entry
        in photosByEntity.entries) {
      pending.add(
        MapEntry<Entity, List<ItemPhoto>>(
          _store._requireEntity(entry.key),
          entry.value,
        ),
      );
    }

    final Set<String> paths = <String>{};
    for (final Entity entity in <Entity>[
      ..._store._anchors,
      ..._store._boxes,
      ..._store._items,
    ]) {
      final List<ItemPhoto> photos = photosByEntity[entity.id] ?? entity.photos;
      for (final ItemPhoto photo in photos) {
        final String? rawPath = photo.path;
        final bool hasPath = rawPath != null && rawPath.trim().isNotEmpty;
        final bool hasStoredBytes =
            (photo.bytes != null && photo.bytes!.isNotEmpty) ||
            photo.inDatabase;
        if (hasPath == hasStoredBytes) {
          throw StateError('Нужно задать либо путь, либо байты фотографии');
        }
        if (hasPath && !paths.add(rawPath.trim())) {
          throw StateError('Этот файл уже используется другой сущностью');
        }
      }
    }

    for (final MapEntry<Entity, List<ItemPhoto>> entry in pending) {
      final List<ItemPhoto> photos = entry.value
          .map(
            (ItemPhoto photo) =>
                photo.path != null && photo.path != photo.path!.trim()
                ? photo.copyWith(path: photo.path!.trim())
                : photo,
          )
          .toList(growable: false);
      _store._replaceEntity(
        entry.key.withPhotos(List<ItemPhoto>.unmodifiable(photos)),
      );
    }
    _store.notifyListeners();
  }

  /// Удаляет фотографию. Главной становится первая оставшаяся.
  Future<CatalogUndo?> removePhoto(String entityId, String photoId) async {
    final Entity entity = _store._requireEntity(entityId);
    ItemPhoto? target;
    for (final ItemPhoto photo in entity.photos) {
      if (photo.id == photoId) {
        target = photo;
        break;
      }
    }
    if (target == null) {
      return null;
    }
    if (target.bytes == null && target.inDatabase) {
      final Uint8List? bytes = await photoBytes(target);
      if (bytes != null) {
        _store._replaceEntity(
          _withPhotosKeepingUpdatedAt(
            entity,
            List<ItemPhoto>.unmodifiable(<ItemPhoto>[
              for (final ItemPhoto photo in entity.photos)
                photo.id == photoId ? photo.copyWith(bytes: bytes) : photo,
            ]),
          ),
        );
      }
    }
    final CatalogData before = _store.snapshot();
    _photoBytesCache.remove(photoId);
    final List<ItemPhoto> photos = entity.photos
        .where((ItemPhoto p) => p.id != photoId)
        .toList(growable: false);
    _store._replaceEntity(
      entity.withPhotos(List<ItemPhoto>.unmodifiable(photos)),
    );
    _store.notifyListeners();
    return _store._recordUndo(before);
  }

  /// Делает фотографию главной: перемещает её в начало массива.
  void setDefaultPhoto(String entityId, String photoId) {
    final Entity entity = _store._requireEntity(entityId);
    final int photoIndex = entity.photos.indexWhere(
      (ItemPhoto p) => p.id == photoId,
    );
    if (photoIndex == -1) {
      throw StateError('Фотография не найдена');
    }
    if (photoIndex == 0) {
      return;
    }
    final List<ItemPhoto> reordered = <ItemPhoto>[
      entity.photos[photoIndex],
      ...entity.photos.where((ItemPhoto p) => p.id != photoId),
    ];
    _store._replaceEntity(
      entity.withPhotos(List<ItemPhoto>.unmodifiable(reordered)),
    );
    _store.notifyListeners();
  }
}
