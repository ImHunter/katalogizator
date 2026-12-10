import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'models/box.dart';
import 'models/item.dart';
import 'models/item_photo.dart';
import 'models/nfc_tag.dart';
import 'models/tag.dart';
import 'models/tag_type.dart';

/// Хранилище каталога: реестр NFC-меток, коробки, вещи, виды тегов и теги.
///
/// Держит данные в памяти и умеет сериализовать их в JSON — это основа
/// файла переноса. Заменяется на постоянное хранилище без изменения экранов.
class CatalogStore extends ChangeNotifier {
  CatalogStore({
    List<NfcTag>? nfcTags,
    List<Box>? boxes,
    List<Item>? items,
    List<TagType>? tagTypes,
    List<Tag>? tags,
  }) {
    if (nfcTags != null) {
      _nfcTags.addAll(nfcTags);
    }
    if (boxes != null) {
      _boxes.addAll(boxes);
    }
    if (items != null) {
      _items.addAll(items);
    }
    if (tagTypes != null) {
      _tagTypes.addAll(tagTypes);
    }
    if (tags != null) {
      _tags.addAll(tags);
    }
  }

  /// Восстанавливает каталог из JSON-строки (содержимое `data.json` в архиве).
  factory CatalogStore.fromJsonString(String source) {
    final Map<String, dynamic> json =
        jsonDecode(source) as Map<String, dynamic>;
    return CatalogStore(
      nfcTags: _list(json['nfcTags'], NfcTag.fromJson),
      boxes: _list(json['boxes'], Box.fromJson),
      items: _list(json['items'], Item.fromJson),
      tagTypes: _list(json['tagTypes'], TagType.fromJson),
      tags: _list(json['tags'], Tag.fromJson),
    );
  }

  static List<T> _list<T>(
    Object? raw,
    T Function(Map<String, dynamic>) build,
  ) {
    final List<dynamic> items = (raw as List<dynamic>?) ?? const <dynamic>[];
    return items
        .map((dynamic e) => build(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  final List<NfcTag> _nfcTags = <NfcTag>[];
  final List<Box> _boxes = <Box>[];
  final List<Item> _items = <Item>[];
  final List<TagType> _tagTypes = <TagType>[];
  final List<Tag> _tags = <Tag>[];
  int _idCounter = 0;

  // --- Реестр меток --------------------------------------------------------

  /// Все метки по UID.
  List<NfcTag> get nfcTags {
    final List<NfcTag> sorted = List<NfcTag>.of(_nfcTags)
      ..sort((NfcTag a, NfcTag b) => a.uid.compareTo(b.uid));
    return List<NfcTag>.unmodifiable(sorted);
  }

  /// Только географические точки.
  List<NfcTag> get geoTags {
    final List<NfcTag> sorted = _nfcTags.where((NfcTag t) => t.isGeo).toList()
      ..sort((NfcTag a, NfcTag b) => a.uid.compareTo(b.uid));
    return List<NfcTag>.unmodifiable(sorted);
  }

  NfcTag? tagById(String id) {
    for (final NfcTag tag in _nfcTags) {
      if (tag.id == id) {
        return tag;
      }
    }
    return null;
  }

  NfcTag? tagByUid(String uid) {
    for (final NfcTag tag in _nfcTags) {
      if (tag.uid == uid) {
        return tag;
      }
    }
    return null;
  }

  // --- Географические точки ------------------------------------------------

  /// Создаёт географическую точку по одному NFC-коду.
  NfcTag addGeoTag(
    String uid, {
    List<String> neighborIds = const <String>[],
  }) {
    final String cleanUid = _requireText(uid, 'NFC-метка точки');
    if (tagByUid(cleanUid) != null) {
      throw StateError('Метка $cleanUid уже есть в реестре');
    }
    final DateTime now = DateTime.now();
    final NfcTag tag = NfcTag(
      id: _newId('geo'),
      uid: cleanUid,
      kind: NfcTagKind.geo,
      createdAt: now,
      updatedAt: now,
    );
    _nfcTags.add(tag);
    if (neighborIds.isEmpty) {
      notifyListeners();
    } else {
      setNeighbors(tag.id, neighborIds);
    }
    return tag;
  }

  /// Удаляет точку. Нельзя, пока на неё ссылается чья-то метка коробки.
  void removeGeoTag(String id) {
    if (_nfcTags.any((NfcTag t) => t.kind == NfcTagKind.box && t.geoTagId == id)) {
      throw StateError('На метку ссылаются коробки');
    }
    _nfcTags.removeWhere((NfcTag t) => t.id == id);
    for (int i = 0; i < _nfcTags.length; i++) {
      final NfcTag tag = _nfcTags[i];
      if (tag.neighborIds.contains(id)) {
        _nfcTags[i] = tag.copyWith(
          neighborIds: tag.neighborIds
              .where((String n) => n != id)
              .toList(growable: false),
        );
      }
    }
    notifyListeners();
  }

  /// Полностью заменяет соседей точки. Связи симметричны.
  void setNeighbors(String geoTagId, List<String> neighborIds) {
    final NfcTag? tag = tagById(geoTagId);
    if (tag == null || !tag.isGeo) {
      throw StateError('Географическая метка $geoTagId не найдена');
    }
    final Set<String> next = neighborIds.toSet()..remove(geoTagId);
    for (final String neighborId in next) {
      final NfcTag? neighbor = tagById(neighborId);
      if (neighbor == null || !neighbor.isGeo) {
        throw StateError('Метка $neighborId не найдена');
      }
    }
    final Set<String> current = tag.neighborIds.toSet();
    final DateTime now = DateTime.now();

    for (final String removed in current.difference(next)) {
      final NfcTag? other = tagById(removed);
      if (other != null) {
        _replaceTag(other.copyWith(
          neighborIds: other.neighborIds
              .where((String n) => n != geoTagId)
              .toList(growable: false),
          updatedAt: now,
        ));
      }
    }
    for (final String added in next.difference(current)) {
      final NfcTag other = tagById(added)!;
      if (!other.neighborIds.contains(geoTagId)) {
        _replaceTag(other.copyWith(
          neighborIds: <String>[...other.neighborIds, geoTagId],
          updatedAt: now,
        ));
      }
    }
    _replaceTag(tag.copyWith(
      neighborIds: next.toList(growable: false),
      updatedAt: now,
    ));
    notifyListeners();
  }

  /// Соседи точки.
  List<NfcTag> neighborsOf(String geoTagId) {
    final NfcTag? tag = tagById(geoTagId);
    if (tag == null) {
      return const <NfcTag>[];
    }
    final List<NfcTag> result = <NfcTag>[];
    for (final String neighborId in tag.neighborIds) {
      final NfcTag? neighbor = tagById(neighborId);
      if (neighbor != null) {
        result.add(neighbor);
      }
    }
    return List<NfcTag>.unmodifiable(result);
  }

  /// Отношение точки к цели поиска: цель, сосед или чужая.
  GeoTagRelation relationTo(String geoTagId, String targetGeoTagId) {
    if (geoTagId == targetGeoTagId) {
      return GeoTagRelation.target;
    }
    final NfcTag? target = tagById(targetGeoTagId);
    if (target != null && target.neighborIds.contains(geoTagId)) {
      return GeoTagRelation.neighbor;
    }
    return GeoTagRelation.other;
  }

  void _replaceTag(NfcTag tag) {
    final int index = _nfcTags.indexWhere((NfcTag t) => t.id == tag.id);
    if (index != -1) {
      _nfcTags[index] = tag;
    }
  }

  // --- Коробки -------------------------------------------------------------

  /// Создаёт коробку. Если сразу указана метка — она привязывается к коробке.
  Box addBox({
    required String label,
    String? uid,
    String? geoTagId,
    String description = '',
  }) {
    if (uid != null && geoTagId == null) {
      throw StateError('Для метки коробки нужно указать географическую точку');
    }
    if (geoTagId != null) {
      _requireGeo(geoTagId);
    }
    final DateTime now = DateTime.now();
    final Box box = Box(
      id: _newId('box'),
      label: _requireText(label, 'подпись коробки'),
      description: description.trim(),
      createdAt: now,
      updatedAt: now,
    );
    _boxes.add(box);
    if (uid != null) {
      setBoxTag(box.id, uid: uid, geoTagId: geoTagId!);
      return boxById(box.id)!;
    }
    notifyListeners();
    return box;
  }

  /// Привязывает NFC-метку к коробке. Переклейка молчаливая: если метка
  /// числилась за другой коробкой, та остаётся без метки.
  void setBoxTag(
    String boxId, {
    required String uid,
    required String geoTagId,
  }) {
    final Box? box = boxById(boxId);
    if (box == null) {
      throw StateError('Коробка $boxId не найдена');
    }
    _requireGeo(geoTagId);
    final String cleanUid = _requireText(uid, 'NFC-метка коробки');
    final NfcTag? existing = tagByUid(cleanUid);
    if (existing != null && existing.isGeo) {
      throw StateError('Эта метка используется как географическая');
    }

    String tagId;
    if (existing != null) {
      for (int i = 0; i < _boxes.length; i++) {
        final Box other = _boxes[i];
        if (other.tagId == existing.id && other.id != boxId) {
          _boxes[i] = other.copyWith(clearTag: true);
        }
      }
      _replaceTag(existing.copyWith(geoTagId: geoTagId));
      tagId = existing.id;
    } else {
      final DateTime now = DateTime.now();
      final NfcTag tag = NfcTag(
        id: _newId('tag'),
        uid: cleanUid,
        kind: NfcTagKind.box,
        geoTagId: geoTagId,
        createdAt: now,
        updatedAt: now,
      );
      _nfcTags.add(tag);
      tagId = tag.id;
    }
    _replaceBox(box.copyWith(tagId: tagId));
    notifyListeners();
  }

  /// Меняет район для уже привязанной метки коробки.
  void setBoxGeoTag(String boxId, String geoTagId) {
    final Box? box = boxById(boxId);
    if (box == null) {
      throw StateError('Коробка $boxId не найдена');
    }
    final NfcTag? tag = tagOfBox(boxId);
    if (tag == null) {
      throw StateError('У коробки нет метки');
    }
    _requireGeo(geoTagId);
    _replaceTag(tag.copyWith(geoTagId: geoTagId));
    notifyListeners();
  }

  /// Снимает метку с коробки, не удаляя её из реестра.
  void clearBoxTag(String boxId) {
    final Box? box = boxById(boxId);
    if (box == null) {
      throw StateError('Коробка $boxId не найдена');
    }
    _replaceBox(box.copyWith(clearTag: true));
    notifyListeners();
  }

  void updateBox(Box box) {
    final int index = _boxes.indexWhere((Box b) => b.id == box.id);
    if (index == -1) {
      throw StateError('Коробка ${box.id} не найдена');
    }
    if (box.tagId != null) {
      final NfcTag? tag = tagById(box.tagId!);
      if (tag == null || tag.kind != NfcTagKind.box) {
        throw StateError('Метка коробки не найдена');
      }
    }
    _boxes[index] = box;
    notifyListeners();
  }

  /// Удаляет коробку. Нельзя, пока в ней лежат вещи.
  void removeBox(String id) {
    if (_items.any((Item item) => item.boxId == id)) {
      throw StateError('В коробке есть вещи');
    }
    _boxes.removeWhere((Box b) => b.id == id);
    notifyListeners();
  }

  Box? boxById(String id) {
    for (final Box box in _boxes) {
      if (box.id == id) {
        return box;
      }
    }
    return null;
  }

  /// Коробка, которой принадлежит NFC-метка с таким UID.
  Box? boxByUid(String uid) {
    final NfcTag? tag = tagByUid(uid);
    if (tag == null || tag.isGeo) {
      return null;
    }
    for (final Box box in _boxes) {
      if (box.tagId == tag.id) {
        return box;
      }
    }
    return null;
  }

  NfcTag? tagOfBox(String boxId) {
    final Box? box = boxById(boxId);
    if (box == null || box.tagId == null) {
      return null;
    }
    return tagById(box.tagId!);
  }

  /// Географическая точка, к которой относится коробка (через её метку).
  NfcTag? geoTagOfBox(String boxId) {
    final NfcTag? tag = tagOfBox(boxId);
    if (tag == null || tag.geoTagId == null) {
      return null;
    }
    return tagById(tag.geoTagId!);
  }

  /// Коробки, чьи метки привязаны к этой точке.
  List<Box> boxesInGeo(String geoTagId) {
    final Set<String> tagIds = _nfcTags
        .where((NfcTag t) => t.kind == NfcTagKind.box && t.geoTagId == geoTagId)
        .map((NfcTag t) => t.id)
        .toSet();
    return List<Box>.unmodifiable(
      _boxes.where((Box b) => b.tagId != null && tagIds.contains(b.tagId)).toList()
        ..sort((Box a, Box b) => a.label.compareTo(b.label)),
    );
  }

  void _replaceBox(Box box) {
    final int index = _boxes.indexWhere((Box b) => b.id == box.id);
    if (index != -1) {
      _boxes[index] = box;
    }
  }

  // --- Вещи ----------------------------------------------------------------

  Item addItem({
    required String name,
    required String boxId,
    String description = '',
    List<ItemPhoto> photos = const <ItemPhoto>[],
    String? defaultPhotoPath,
    List<String> tagIds = const <String>[],
  }) {
    _requireBox(boxId);
    _requireTags(tagIds);
    final List<ItemPhoto> normalizedPhotos =
        List<ItemPhoto>.unmodifiable(photos);
    final DateTime now = DateTime.now();
    final Item item = Item(
      id: _newId('item'),
      name: _requireText(name, 'название вещи'),
      description: description.trim(),
      boxId: boxId,
      photos: normalizedPhotos,
      defaultPhotoPath:
          _resolveDefaultPhoto(normalizedPhotos, defaultPhotoPath),
      tagIds: _normalizeTagIds(tagIds),
      createdAt: now,
      updatedAt: now,
    );
    _items.add(item);
    notifyListeners();
    return item;
  }

  void updateItem(Item item) {
    final int index = _items.indexWhere((Item i) => i.id == item.id);
    if (index == -1) {
      throw StateError('Вещь ${item.id} не найдена');
    }
    _requireBox(item.boxId);
    _requireTags(item.tagIds);
    _items[index] = item.copyWith(
      tagIds: _normalizeTagIds(item.tagIds),
      defaultPhotoPath: _resolveDefaultPhoto(item.photos, item.defaultPhotoPath),
      clearDefaultPhoto: item.photos.isEmpty,
    );
    notifyListeners();
  }

  /// Перекладывает вещь в другую коробку — простая замена, без подтверждений.
  void moveItem(String itemId, String boxId) {
    _requireBox(boxId);
    final int index = _items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    _items[index] = _items[index].copyWith(boxId: boxId);
    notifyListeners();
  }

  void removeItem(String id) {
    _items.removeWhere((Item item) => item.id == id);
    notifyListeners();
  }

  /// Добавляет фотографию. Первое фото становится фотографией по умолчанию.
  void addItemPhoto(
    String itemId, {
    required String path,
    String caption = '',
  }) {
    final int index = _items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    final Item item = _items[index];
    final String photoPath = _requireText(path, 'путь фотографии');
    if (item.photos.any((ItemPhoto p) => p.path == photoPath)) {
      throw StateError('Эта фотография уже добавлена');
    }
    final List<ItemPhoto> photos = <ItemPhoto>[
      ...item.photos,
      ItemPhoto(path: photoPath, caption: caption.trim()),
    ];
    _items[index] = item.copyWith(
      photos: List<ItemPhoto>.unmodifiable(photos),
      defaultPhotoPath: item.defaultPhotoPath ?? photoPath,
    );
    notifyListeners();
  }

  /// Меняет текстовое описание фотографии.
  void updateItemPhotoCaption(String itemId, String path, String caption) {
    final int index = _items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    final Item item = _items[index];
    final List<ItemPhoto> photos = item.photos
        .map((ItemPhoto p) =>
            p.path == path ? p.copyWith(caption: caption.trim()) : p)
        .toList(growable: false);
    _items[index] =
        item.copyWith(photos: List<ItemPhoto>.unmodifiable(photos));
    notifyListeners();
  }

  /// Удаляет фотографию. Если удалили основную, основной становится первая
  /// из оставшихся.
  void removeItemPhoto(String itemId, String path) {
    final int index = _items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    final Item item = _items[index];
    final List<ItemPhoto> photos = item.photos
        .where((ItemPhoto p) => p.path != path)
        .toList(growable: false);
    final bool wasDefault = item.defaultPhotoPath == path;
    _items[index] = item.copyWith(
      photos: List<ItemPhoto>.unmodifiable(photos),
      defaultPhotoPath: wasDefault && photos.isNotEmpty
          ? photos.first.path
          : item.defaultPhotoPath,
      clearDefaultPhoto: photos.isEmpty,
    );
    notifyListeners();
  }

  /// Назначает фотографию по умолчанию.
  void setDefaultPhoto(String itemId, String path) {
    final int index = _items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    final Item item = _items[index];
    if (!item.photos.any((ItemPhoto p) => p.path == path)) {
      throw StateError('Фотография не найдена');
    }
    _items[index] = item.copyWith(defaultPhotoPath: path);
    notifyListeners();
  }

  Item? itemById(String id) {
    for (final Item item in _items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  /// Вещи в коробке.
  List<Item> itemsIn(String boxId) {
    return List<Item>.unmodifiable(
      _items.where((Item item) => item.boxId == boxId).toList()
        ..sort((Item a, Item b) => a.name.compareTo(b.name)),
    );
  }

  int itemCount(String boxId) => itemsIn(boxId).length;

  /// Поиск вещей по названию.
  List<Item> searchItems(String query) {
    final String normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return items;
    }
    return List<Item>.unmodifiable(
      _items
          .where((Item item) => item.name.toLowerCase().contains(normalized))
          .toList()
        ..sort((Item a, Item b) => a.name.compareTo(b.name)),
    );
  }

  /// Все вещи по алфавиту.
  List<Item> get items {
    final List<Item> sorted = List<Item>.of(_items)
      ..sort((Item a, Item b) => a.name.compareTo(b.name));
    return List<Item>.unmodifiable(sorted);
  }

  /// Все коробки по алфавиту.
  List<Box> get boxes {
    final List<Box> sorted = List<Box>.of(_boxes)
      ..sort((Box a, Box b) => a.label.compareTo(b.label));
    return List<Box>.unmodifiable(sorted);
  }

  // --- Виды тегов и теги ---------------------------------------------------

  /// Виды тегов: сначала по рангу, затем по алфавиту.
  List<TagType> get tagTypes {
    final List<TagType> sorted = List<TagType>.of(_tagTypes)
      ..sort((TagType a, TagType b) {
        final int byRank = a.rank.compareTo(b.rank);
        return byRank != 0 ? byRank : a.name.compareTo(b.name);
      });
    return List<TagType>.unmodifiable(sorted);
  }

  /// Следующий свободный ранг для нового вида тегов.
  int get nextTagTypeRank {
    int maxRank = -1;
    for (final TagType type in _tagTypes) {
      if (type.rank > maxRank) {
        maxRank = type.rank;
      }
    }
    return maxRank + 1;
  }

  /// Все теги по алфавиту.
  List<Tag> get tags {
    final List<Tag> sorted = List<Tag>.of(_tags)
      ..sort((Tag a, Tag b) => a.name.compareTo(b.name));
    return List<Tag>.unmodifiable(sorted);
  }

  TagType addTagType(String name, {int? rank}) {
    final String normalized = _requireText(name, 'название вида тегов');
    if (_tagTypes.any((TagType type) => type.name == normalized)) {
      throw StateError('Вид тегов «$normalized» уже существует');
    }
    final DateTime now = DateTime.now();
    final TagType type = TagType(
      id: _newId('tagtype'),
      name: normalized,
      rank: rank ?? nextTagTypeRank,
      createdAt: now,
      updatedAt: now,
    );
    _tagTypes.add(type);
    notifyListeners();
    return type;
  }

  void updateTagType(TagType type) {
    final int index = _tagTypes.indexWhere((TagType t) => t.id == type.id);
    if (index == -1) {
      throw StateError('Вид тегов ${type.id} не найден');
    }
    final String normalized = _requireText(type.name, 'название вида тегов');
    if (_tagTypes
        .any((TagType t) => t.id != type.id && t.name == normalized)) {
      throw StateError('Вид тегов «$normalized» уже существует');
    }
    _tagTypes[index] = type.copyWith(name: normalized);
    notifyListeners();
  }

  /// Удаляет вид тегов вместе с его значениями; значения снимаются с вещей.
  void removeTagType(String id) {
    final Set<String> removedTagIds = _tags
        .where((Tag tag) => tag.tagTypeId == id)
        .map((Tag tag) => tag.id)
        .toSet();
    _tagTypes.removeWhere((TagType type) => type.id == id);
    _tags.removeWhere((Tag tag) => tag.tagTypeId == id);
    _stripTagsFromItems(removedTagIds);
    notifyListeners();
  }

  TagType? tagTypeById(String id) {
    for (final TagType type in _tagTypes) {
      if (type.id == id) {
        return type;
      }
    }
    return null;
  }

  List<Tag> tagsOfType(String tagTypeId) {
    return List<Tag>.unmodifiable(
      _tags.where((Tag tag) => tag.tagTypeId == tagTypeId).toList()
        ..sort((Tag a, Tag b) => a.name.compareTo(b.name)),
    );
  }

  Tag addTag({required String tagTypeId, required String name}) {
    _requireTagType(tagTypeId);
    final String normalized = _requireText(name, 'название тега');
    if (_tags.any((Tag tag) =>
        tag.tagTypeId == tagTypeId && tag.name == normalized)) {
      throw StateError('Тег «$normalized» уже есть в этом виде');
    }
    final DateTime now = DateTime.now();
    final Tag tag = Tag(
      id: _newId('tag'),
      tagTypeId: tagTypeId,
      name: normalized,
      createdAt: now,
      updatedAt: now,
    );
    _tags.add(tag);
    notifyListeners();
    return tag;
  }

  void updateTag(Tag tag) {
    final int index = _tags.indexWhere((Tag t) => t.id == tag.id);
    if (index == -1) {
      throw StateError('Тег ${tag.id} не найден');
    }
    _requireTagType(tag.tagTypeId);
    final String normalized = _requireText(tag.name, 'название тега');
    if (_tags.any((Tag t) =>
        t.id != tag.id &&
        t.tagTypeId == tag.tagTypeId &&
        t.name == normalized)) {
      throw StateError('Тег «$normalized» уже есть в этом виде');
    }
    _tags[index] = tag.copyWith(name: normalized);
    notifyListeners();
  }

  /// Удаляет тег и снимает его со всех вещей.
  void removeTag(String id) {
    _tags.removeWhere((Tag tag) => tag.id == id);
    _stripTagsFromItems(<String>{id});
    notifyListeners();
  }

  Tag? catalogTagById(String id) {
    for (final Tag tag in _tags) {
      if (tag.id == id) {
        return tag;
      }
    }
    return null;
  }

  /// Полностью заменяет набор тегов у вещи.
  void setItemTags(String itemId, List<String> tagIds) {
    final int index = _items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    _requireTags(tagIds);
    _items[index] = _items[index].copyWith(tagIds: _normalizeTagIds(tagIds));
    notifyListeners();
  }

  /// Теги вещи.
  List<Tag> tagsOfItem(String itemId) {
    final Item? item = itemById(itemId);
    if (item == null) {
      return const <Tag>[];
    }
    final List<Tag> result = <Tag>[];
    for (final String tagId in item.tagIds) {
      final Tag? tag = catalogTagById(tagId);
      if (tag != null) {
        result.add(tag);
      }
    }
    return List<Tag>.unmodifiable(result);
  }

  List<Item> itemsWithTag(String tagId) {
    return List<Item>.unmodifiable(
      _items.where((Item item) => item.tagIds.contains(tagId)).toList()
        ..sort((Item a, Item b) => a.name.compareTo(b.name)),
    );
  }

  List<Item> itemsWithAnyTag(Iterable<String> tagIds) {
    final Set<String> wanted = tagIds.toSet();
    if (wanted.isEmpty) {
      return items;
    }
    return List<Item>.unmodifiable(
      _items.where((Item item) => item.tagIds.any(wanted.contains)).toList()
        ..sort((Item a, Item b) => a.name.compareTo(b.name)),
    );
  }

  // --- Поиск по метке ------------------------------------------------------

  /// Что стоит за NFC-кодом: коробка или географическая точка.
  Object? findByUid(String uid) {
    final NfcTag? tag = tagByUid(uid);
    if (tag == null) {
      return null;
    }
    if (tag.isGeo) {
      return tag;
    }
    for (final Box box in _boxes) {
      if (box.tagId == tag.id) {
        return box;
      }
    }
    return tag;
  }

  // --- Сериализация --------------------------------------------------------

  /// Содержимое `data.json` файла каталога.
  String toJsonString() {
    return jsonEncode(<String, dynamic>{
      'version': 5,
      'nfcTags': _nfcTags.map((NfcTag t) => t.toJson()).toList(),
      'boxes': _boxes.map((Box b) => b.toJson()).toList(),
      'items': _items.map((Item i) => i.toJson()).toList(),
      'tagTypes': _tagTypes.map((TagType t) => t.toJson()).toList(),
      'tags': _tags.map((Tag t) => t.toJson()).toList(),
    });
  }

  /// Полная замена содержимого — так работает импорт.
  void replaceWith(CatalogStore other) {
    _nfcTags
      ..clear()
      ..addAll(other._nfcTags);
    _boxes
      ..clear()
      ..addAll(other._boxes);
    _items
      ..clear()
      ..addAll(other._items);
    _tagTypes
      ..clear()
      ..addAll(other._tagTypes);
    _tags
      ..clear()
      ..addAll(other._tags);
    notifyListeners();
  }

  // --- Внутреннее ----------------------------------------------------------

  void _requireGeo(String geoTagId) {
    final NfcTag? tag = tagById(geoTagId);
    if (tag == null || !tag.isGeo) {
      throw StateError('Географическая метка $geoTagId не найдена');
    }
  }

  void _requireBox(String boxId) {
    if (boxById(boxId) == null) {
      throw StateError('Коробка $boxId не найдена');
    }
  }

  void _requireTagType(String tagTypeId) {
    if (tagTypeById(tagTypeId) == null) {
      throw StateError('Вид тегов $tagTypeId не найден');
    }
  }

  void _requireTags(List<String> tagIds) {
    // Один вид — максимум один тег: «Летняя» и «Зимняя» одновременно нельзя.
    final Set<String> usedTypes = <String>{};
    for (final String tagId in tagIds) {
      final Tag? tag = catalogTagById(tagId);
      if (tag == null) {
        throw StateError('Тег $tagId не найден');
      }
      if (!usedTypes.add(tag.tagTypeId)) {
        final String typeName = tagTypeById(tag.tagTypeId)?.name ?? 'вид';
        throw StateError('У вещи может быть только один тег вида «$typeName»');
      }
    }
  }

  List<String> _normalizeTagIds(List<String> tagIds) {
    final List<String> result = <String>[];
    for (final String tagId in tagIds) {
      if (!result.contains(tagId)) {
        result.add(tagId);
      }
    }
    return List<String>.unmodifiable(result);
  }

  void _stripTagsFromItems(Set<String> tagIds) {
    if (tagIds.isEmpty) {
      return;
    }
    for (int i = 0; i < _items.length; i++) {
      final Item item = _items[i];
      if (item.tagIds.any(tagIds.contains)) {
        _items[i] = item.copyWith(
          tagIds: item.tagIds
              .where((String id) => !tagIds.contains(id))
              .toList(growable: false),
        );
      }
    }
  }

  String? _resolveDefaultPhoto(List<ItemPhoto> photos, String? requested) {
    if (photos.isEmpty) {
      return null;
    }
    if (requested != null &&
        photos.any((ItemPhoto photo) => photo.path == requested)) {
      return requested;
    }
    return photos.first.path;
  }

  String _requireText(String value, String field) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(value, field, 'не может быть пустым');
    }
    return trimmed;
  }

  String _newId(String prefix) {
    _idCounter += 1;
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}-$_idCounter';
  }
}

/// Отношение метки к цели поиска.
enum GeoTagRelation {
  /// Метка самой коробки — «горячо».
  target,

  /// Соседняя метка — «тепло».
  neighbor,

  /// Всё остальное — «холодно».
  other,
}
