import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'models/item.dart';
import 'models/item_photo.dart';
import 'models/nfc_tag.dart';
import 'models/tag.dart';
import 'models/tag_type.dart';

/// Хранилище каталога: реестр NFC-меток, вещи, виды тегов и теги.
///
/// Отдельной сущности «коробка» нет: коробка — это NFC-метка с признаком
/// [NfcTagKind.box], вещь ссылается на неё. Держит данные в памяти и умеет
/// сериализовать их в JSON — это основа файла переноса.
class CatalogStore extends ChangeNotifier {
  CatalogStore({
    List<NfcTag>? nfcTags,
    List<Item>? items,
    List<TagType>? tagTypes,
    List<Tag>? tags,
  }) {
    if (nfcTags != null) {
      _nfcTags.addAll(nfcTags);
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
  ///
  /// После чтения ссылки проверяются: файл мог быть отредактирован руками или
  /// прийти с другой версии приложения.
  factory CatalogStore.fromJsonString(String source) {
    final Map<String, dynamic> json =
        jsonDecode(source) as Map<String, dynamic>;
    final CatalogStore store = CatalogStore(
      nfcTags: _list(json['nfcTags'], NfcTag.fromJson),
      items: _list(json['items'], Item.fromJson),
      tagTypes: _list(json['tagTypes'], TagType.fromJson),
      tags: _list(json['tags'], Tag.fromJson),
    );
    store.repairIntegrity();
    return store;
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

  /// Географические точки по UID.
  List<NfcTag> get geoTags {
    final List<NfcTag> sorted = _nfcTags.where((NfcTag t) => t.isGeo).toList()
      ..sort((NfcTag a, NfcTag b) => a.uid.compareTo(b.uid));
    return List<NfcTag>.unmodifiable(sorted);
  }

  /// Коробки (метки с признаком box) по подписи.
  List<NfcTag> get boxTags {
    final List<NfcTag> sorted =
        _nfcTags.where((NfcTag t) => t.isBox).toList()
          ..sort((NfcTag a, NfcTag b) => a.displayName.compareTo(b.displayName));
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

  /// Создаёт метку коробки. Район обязателен.
  NfcTag addBoxTag({
    required String uid,
    required String geoTagId,
    String label = '',
    String description = '',
  }) {
    final String cleanUid = _requireText(uid, 'NFC-метка коробки');
    _requireGeo(geoTagId);
    if (tagByUid(cleanUid) != null) {
      throw StateError('Метка $cleanUid уже есть в реестре');
    }
    final DateTime now = DateTime.now();
    final NfcTag tag = NfcTag(
      id: _newId('box'),
      uid: cleanUid,
      kind: NfcTagKind.box,
      label: label.trim(),
      description: description.trim(),
      geoTagId: geoTagId,
      createdAt: now,
      updatedAt: now,
    );
    _nfcTags.add(tag);
    notifyListeners();
    return tag;
  }

  /// Меняет признак метки: точка `geo` ↔ коробка `box`.
  ///
  /// Коробку с вещами в точку не превратить. Обратное превращение требует
  /// района. Ограничения и предупреждения показывает интерфейс, хранилище
  /// держит инварианты.
  void changeKind(
    String id, {
    String? geoTagId,
    String? label,
    String? description,
  }) {
    final NfcTag? tag = tagById(id);
    if (tag == null) {
      throw StateError('Метка $id не найдена');
    }

    if (tag.isGeo) {
      if (geoTagId == null) {
        throw StateError('Для коробки нужен район');
      }
      if (geoTagId == id) {
        throw StateError('Район не может указывать на саму метку');
      }
      _requireGeo(geoTagId);
      // Метка перестаёт быть точкой — убираем её из чужих соседей.
      for (int i = 0; i < _nfcTags.length; i++) {
        final NfcTag other = _nfcTags[i];
        if (other.neighborIds.contains(id)) {
          _nfcTags[i] = other.copyWith(
            neighborIds: other.neighborIds
                .where((String n) => n != id)
                .toList(growable: false),
          );
        }
      }
      _replaceTag(tag.copyWith(
        kind: NfcTagKind.box,
        label: (label ?? '').trim(),
        description: (description ?? '').trim(),
        geoTagId: geoTagId,
        neighborIds: const <String>[],
      ));
    } else {
      if (_items.any((Item item) => item.boxTagId == id)) {
        throw StateError('В коробке есть вещи');
      }
      _replaceTag(tag.copyWith(
        kind: NfcTagKind.geo,
        label: '',
        description: '',
        clearGeoTag: true,
        neighborIds: const <String>[],
      ));
    }
    notifyListeners();
  }

  /// Обновляет подпись, описание и район метки коробки.
  void updateBoxTag(NfcTag tag) {
    final NfcTag? current = tagById(tag.id);
    if (current == null || !current.isBox) {
      throw StateError('Метка коробки ${tag.id} не найдена');
    }
    final NfcTag? byUid = tagByUid(tag.uid);
    if (byUid != null && byUid.id != tag.id) {
      throw StateError('Метка ${tag.uid} уже есть в реестре');
    }
    _requireGeo(tag.geoTagId ?? '');
    _replaceTag(tag);
    notifyListeners();
  }

  /// Удаляет метку из реестра.
  ///
  /// Коробку с вещами удалить нельзя: сначала вещи нужно переложить.
  void removeNfcTag(String id) {
    final NfcTag? tag = tagById(id);
    if (tag == null) {
      return;
    }
    if (tag.isBox && _items.any((Item item) => item.boxTagId == id)) {
      throw StateError('В коробке есть вещи');
    }
    if (tag.isGeo &&
        _nfcTags.any((NfcTag t) => t.isBox && t.geoTagId == id)) {
      throw StateError('На точку ссылаются коробки');
    }
    _nfcTags.removeWhere((NfcTag t) => t.id == id);
    for (int i = 0; i < _nfcTags.length; i++) {
      final NfcTag other = _nfcTags[i];
      if (other.neighborIds.contains(id)) {
        _nfcTags[i] = other.copyWith(
          neighborIds: other.neighborIds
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

  // --- Вещи ----------------------------------------------------------------

  Item addItem({
    required String name,
    String? boxTagId,
    String description = '',
    List<ItemPhoto> photos = const <ItemPhoto>[],
    List<String> tagIds = const <String>[],
  }) {
    _requireBoxTag(boxTagId);
    _requireTags(tagIds);
    final DateTime now = DateTime.now();
    final Item item = Item(
      id: _newId('item'),
      name: _requireText(name, 'название вещи'),
      description: description.trim(),
      boxTagId: boxTagId,
      photos: List<ItemPhoto>.unmodifiable(photos),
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
    _requireBoxTag(item.boxTagId);
    _requireTags(item.tagIds);
    _items[index] = item.copyWith(
      photos: List<ItemPhoto>.unmodifiable(item.photos),
      tagIds: _normalizeTagIds(item.tagIds),
    );
    notifyListeners();
  }

  /// Меняет метку коробки у вещи. `null` — снять метку.
  void moveItem(String itemId, String? boxTagId) {
    _requireBoxTag(boxTagId);
    final int index = _items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    _items[index] = boxTagId == null
        ? _items[index].copyWith(clearBoxTag: true)
        : _items[index].copyWith(boxTagId: boxTagId);
    notifyListeners();
  }

  /// Привязывает вещь к коробке по UID отсканированной метки.
  ///
  /// Работает без подтверждений: выбранная вещь молча переезжает в коробку,
  /// чья метка только что считана.
  NfcTag bindItemByTagUid(String itemId, String uid) {
    final NfcTag? tag = tagByUid(uid.trim());
    if (tag == null) {
      throw StateError('Метка ${uid.trim()} не найдена в реестре');
    }
    if (!tag.isBox) {
      throw StateError('Это географическая точка, а не метка коробки');
    }
    moveItem(itemId, tag.id);
    return tag;
  }

  void removeItem(String id) {
    _items.removeWhere((Item item) => item.id == id);
    notifyListeners();
  }

  /// Добавляет фотографию в конец. Первое фото становится основным.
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
    // Один файл принадлежит ровно одной вещи.
    final bool taken = _items.any((Item other) => other.photos
        .any((ItemPhoto p) => p.path == photoPath));
    if (taken) {
      throw StateError('Этот файл уже используется другой вещью');
    }
    final List<ItemPhoto> photos = <ItemPhoto>[
      ...item.photos,
      ItemPhoto(path: photoPath, caption: caption.trim()),
    ];
    _items[index] = item.copyWith(
      photos: List<ItemPhoto>.unmodifiable(photos),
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

  /// Удаляет фотографию. Основной становится первая оставшаяся.
  void removeItemPhoto(String itemId, String path) {
    final int index = _items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    final Item item = _items[index];
    final List<ItemPhoto> photos = item.photos
        .where((ItemPhoto p) => p.path != path)
        .toList(growable: false);
    _items[index] = item.copyWith(
      photos: List<ItemPhoto>.unmodifiable(photos),
    );
    notifyListeners();
  }

  /// Делает фотографию основной: перемещает её в начало массива.
  void setDefaultPhoto(String itemId, String path) {
    final int index = _items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    final Item item = _items[index];
    final int photoIndex =
        item.photos.indexWhere((ItemPhoto p) => p.path == path);
    if (photoIndex == -1) {
      throw StateError('Фотография не найдена');
    }
    if (photoIndex == 0) {
      return;
    }
    final List<ItemPhoto> reordered = <ItemPhoto>[
      item.photos[photoIndex],
      ...item.photos.where((ItemPhoto p) => p.path != path),
    ];
    _items[index] = item.copyWith(
      photos: List<ItemPhoto>.unmodifiable(reordered),
    );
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

  /// Вещи в коробке (по метке коробки).
  List<Item> itemsInBox(String? boxTagId) {
    if (boxTagId == null) {
      return List<Item>.unmodifiable(
        _items.where((Item item) => item.boxTagId == null).toList()
          ..sort((Item a, Item b) => a.name.compareTo(b.name)),
      );
    }
    return List<Item>.unmodifiable(
      _items.where((Item item) => item.boxTagId == boxTagId).toList()
        ..sort((Item a, Item b) => a.name.compareTo(b.name)),
    );
  }

  int itemCount(String boxTagId) => itemsInBox(boxTagId).length;

  /// Коробки, привязанные к точке.
  List<NfcTag> boxesInGeo(String geoTagId) {
    final List<NfcTag> sorted = _nfcTags
        .where((NfcTag t) => t.isBox && t.geoTagId == geoTagId)
        .toList()
      ..sort((NfcTag a, NfcTag b) => a.displayName.compareTo(b.displayName));
    return List<NfcTag>.unmodifiable(sorted);
  }

  /// Все вещи по алфавиту.
  List<Item> get items {
    final List<Item> sorted = List<Item>.of(_items)
      ..sort((Item a, Item b) => a.name.compareTo(b.name));
    return List<Item>.unmodifiable(sorted);
  }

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

  // --- Виды тегов и теги ---------------------------------------------------

  /// Виды тегов в заданном порядке.
  List<TagType> get tagTypes => List<TagType>.unmodifiable(_tagTypes);

  TagType addTagType(String name) {
    final String normalized = _requireText(name, 'название вида тегов');
    if (_tagTypes.any((TagType type) => type.name == normalized)) {
      throw StateError('Вид тегов «$normalized» уже существует');
    }
    final DateTime now = DateTime.now();
    final TagType type = TagType(
      id: _newId('tagtype'),
      name: normalized,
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

  /// Меняет порядок видов тегов: переставляет вид на позицию [newIndex].
  void moveTagType(String id, int newIndex) {
    final int from = _tagTypes.indexWhere((TagType t) => t.id == id);
    if (from == -1) {
      throw StateError('Вид тегов $id не найден');
    }
    final TagType type = _tagTypes.removeAt(from);
    final int to = newIndex.clamp(0, _tagTypes.length);
    _tagTypes.insert(to, type);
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

  /// Теги одного вида, по алфавиту.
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

  /// Все теги каталога по алфавиту.
  List<Tag> get tags {
    final List<Tag> sorted = List<Tag>.of(_tags)
      ..sort((Tag a, Tag b) => a.name.compareTo(b.name));
    return List<Tag>.unmodifiable(sorted);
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

  // --- Сериализация --------------------------------------------------------

  /// Содержимое `data.json` файла каталога.
  String toJsonString() {
    return jsonEncode(<String, dynamic>{
      'version': 7,
      'nfcTags': _nfcTags.map((NfcTag t) => t.toJson()).toList(),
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

  // --- Целостность ---------------------------------------------------------

  /// Проверяет и починяет ссылочную целостность после импорта.
  ///
  /// Возвращает список исправлений; пустой список — данные корректны.
  List<String> repairIntegrity() {
    final List<String> issues = <String>[];

    // 1. UID уникален и не пуст.
    final Set<String> seenUids = <String>{};
    for (int i = 0; i < _nfcTags.length; i++) {
      final NfcTag tag = _nfcTags[i];
      if (tag.uid.trim().isEmpty || !seenUids.add(tag.uid)) {
        issues.add('Удалена метка с пустым или повторным UID');
        _nfcTags.removeAt(i);
        i--;
      }
    }
    final Map<String, NfcTag> byId = <String, NfcTag>{
      for (final NfcTag tag in _nfcTags) tag.id: tag,
    };

    // 2. Роли меток: geo — только соседи, box — только район.
    for (int i = 0; i < _nfcTags.length; i++) {
      final NfcTag tag = _nfcTags[i];
      String? geoTagId = tag.geoTagId;
      List<String> neighbors = tag.neighborIds;

      if (tag.isGeo) {
        if (geoTagId != null) {
          issues.add('У гео-метки ${tag.uid} снят район');
          geoTagId = null;
        }
        final List<String> cleaned = <String>[];
        for (final String neighborId in neighbors) {
          final NfcTag? target = byId[neighborId];
          if (target == null || !target.isGeo || neighborId == tag.id) {
            issues.add('У метки ${tag.uid} убрана битая соседняя ссылка');
            continue;
          }
          if (!cleaned.contains(neighborId)) {
            cleaned.add(neighborId);
          }
        }
        neighbors = cleaned;
      } else {
        if (geoTagId != null) {
          final NfcTag? target = byId[geoTagId];
          if (target == null || !target.isGeo) {
            issues.add('У метки коробки ${tag.uid} снят некорректный район');
            geoTagId = null;
          }
        }
        if (neighbors.isNotEmpty) {
          issues.add('У метки коробки ${tag.uid} очищены соседи');
          neighbors = const <String>[];
        }
      }

      if (geoTagId != tag.geoTagId ||
          !listEquals(neighbors, tag.neighborIds)) {
        _nfcTags[i] = tag.copyWith(
          geoTagId: geoTagId,
          clearGeoTag: geoTagId == null,
          neighborIds: List<String>.unmodifiable(neighbors),
        );
      }
    }

    // 3. Соседство симметрично: при импорте перезаписываем обе стороны.
    final Map<String, Set<String>> links = <String, Set<String>>{
      for (final NfcTag tag in _nfcTags)
        if (tag.isGeo) tag.id: tag.neighborIds.toSet(),
    };
    final Map<String, Set<String>> symmetric = <String, Set<String>>{
      for (final String id in links.keys) id: <String>{...links[id]!},
    };
    for (final MapEntry<String, Set<String>> entry in links.entries) {
      for (final String neighborId in entry.value) {
        symmetric[neighborId]?.add(entry.key);
      }
    }
    for (int i = 0; i < _nfcTags.length; i++) {
      final NfcTag tag = _nfcTags[i];
      if (!tag.isGeo) {
        continue;
      }
      final Set<String> next = symmetric[tag.id] ?? <String>{};
      if (!setEquals(next, tag.neighborIds.toSet())) {
        issues.add('Восстановлена симметрия соседства у ${tag.uid}');
        _nfcTags[i] = tag.copyWith(
          neighborIds: List<String>.unmodifiable(next),
        );
      }
    }

    // 4. Метка коробки без района удаляется, вещи отвязываются.
    final Set<String> brokenBoxTags = <String>{
      for (final NfcTag tag in _nfcTags)
        if (tag.isBox && tag.geoTagId == null) tag.id,
    };
    if (brokenBoxTags.isNotEmpty) {
      issues.add('Удалено меток коробок без района: ${brokenBoxTags.length}');
      _nfcTags.removeWhere((NfcTag t) => brokenBoxTags.contains(t.id));
      for (int i = 0; i < _items.length; i++) {
        if (brokenBoxTags.contains(_items[i].boxTagId)) {
          issues.add('У вещи «${_items[i].name}» снята метка удалённой коробки');
          _items[i] = _items[i].copyWith(clearBoxTag: true);
        }
      }
    }

    // 5. Вещи: метка коробки существует, теги валидны, фото без дублей.
    final Set<String> usedPaths = <String>{};
    for (int i = 0; i < _items.length; i++) {
      final Item item = _items[i];
      String? boxTagId = item.boxTagId;
      if (boxTagId != null) {
        final NfcTag? tag = byId[boxTagId];
        if (tag == null || !tag.isBox) {
          issues.add('У вещи «${item.name}» снята некорректная метка коробки');
          boxTagId = null;
        }
      }
      final Set<String> usedTypes = <String>{};
      final List<String> cleanedTags = <String>[];
      for (final String tagId in item.tagIds) {
        final Tag? tag = catalogTagById(tagId);
        if (tag == null || !usedTypes.add(tag.tagTypeId)) {
          issues.add('У вещи «${item.name}» убран некорректный тег');
          continue;
        }
        cleanedTags.add(tagId);
      }
      final List<ItemPhoto> cleanedPhotos = <ItemPhoto>[];
      for (final ItemPhoto photo in item.photos) {
        if (photo.path.trim().isEmpty || !usedPaths.add(photo.path)) {
          issues.add('У вещи «${item.name}» убрано битое фото');
          continue;
        }
        cleanedPhotos.add(photo);
      }
      if (boxTagId != item.boxTagId ||
          !listEquals(cleanedTags, item.tagIds) ||
          !listEquals(cleanedPhotos, item.photos)) {
        _items[i] = item.copyWith(
          boxTagId: boxTagId,
          clearBoxTag: boxTagId == null,
          tagIds: List<String>.unmodifiable(cleanedTags),
          photos: List<ItemPhoto>.unmodifiable(cleanedPhotos),
        );
      }
    }

    // 4. Теги: вид существует.
    for (int i = 0; i < _tags.length; i++) {
      if (tagTypeById(_tags[i].tagTypeId) == null) {
        issues.add('Удалён тег «${_tags[i].name}»: вид не найден');
        _tags.removeAt(i);
        i--;
      }
    }

    if (issues.isNotEmpty) {
      notifyListeners();
    }
    return List<String>.unmodifiable(issues);
  }

  // --- Внутреннее ----------------------------------------------------------

  void _requireGeo(String geoTagId) {
    final NfcTag? tag = tagById(geoTagId);
    if (tag == null || !tag.isGeo) {
      throw StateError('Географическая метка $geoTagId не найдена');
    }
  }

  void _requireBoxTag(String? boxTagId) {
    if (boxTagId == null) {
      return;
    }
    final NfcTag? tag = tagById(boxTagId);
    if (tag == null || !tag.isBox) {
      throw StateError('Метка коробки $boxTagId не найдена');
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
