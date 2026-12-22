part of '../catalog_store.dart';

/// Виды тегов, значения тегов и их привязка к вещам.
class CatalogTagService {
  CatalogTagService(this._store);

  final CatalogStore _store;

  /// Виды тегов по алфавиту названий.
  List<TagType> get tagTypes {
    final List<TagType> sorted = List<TagType>.of(_store._tagTypes)
      ..sort(
        (TagType a, TagType b) =>
            CatalogQueries.searchKey(a.name)
                .compareTo(CatalogQueries.searchKey(b.name)),
      );
    return List<TagType>.unmodifiable(sorted);
  }

  TagType addTagType(String name, {int color = kDefaultTagTypeColor}) {
    final String normalized = _store._requireText(name, 'название вида тегов');
    if (_store._tagTypes.any((TagType type) => type.name == normalized)) {
      throw StateError('Вид тегов «$normalized» уже существует');
    }
    final DateTime now = DateTime.now();
    final TagType type = TagType(
      id: _store._newId('tagtype'),
      name: normalized,
      color: color,
      createdAt: now,
      updatedAt: now,
    );
    _store._tagTypes.add(type);
    _store.notifyListeners();
    return type;
  }

  void updateTagType(TagType type) {
    final int index = _store._tagTypes.indexWhere(
      (TagType t) => t.id == type.id,
    );
    if (index == -1) {
      throw StateError('Вид тегов ${type.id} не найден');
    }
    final String normalized = _store._requireText(
      type.name,
      'название вида тегов',
    );
    if (_store._tagTypes.any(
      (TagType t) => t.id != type.id && t.name == normalized,
    )) {
      throw StateError('Вид тегов «$normalized» уже существует');
    }
    _store._tagTypes[index] = type.copyWith(name: normalized);
    _store.notifyListeners();
  }

  /// Удаляет вид тегов вместе с его значениями; значения снимаются с вещей.
  CatalogUndo? removeTagType(String id) {
    final CatalogData before = _store.snapshot();
    final Set<String> removedTagIds = _store._tags
        .where((Tag tag) => tag.tagTypeId == id)
        .map((Tag tag) => tag.id)
        .toSet();
    _store._tagTypes.removeWhere((TagType type) => type.id == id);
    _store._tags.removeWhere((Tag tag) => tag.tagTypeId == id);
    _stripTagsFromItems(removedTagIds);
    _store.notifyListeners();
    return _store._recordUndo(before);
  }

  TagType? tagTypeById(String id) {
    for (final TagType type in _store._tagTypes) {
      if (type.id == id) {
        return type;
      }
    }
    return null;
  }

  /// Цвет тега по цвету его вида; неизвестный вид даёт цвет по умолчанию.
  int colorOfTag(Tag tag) =>
      tagTypeById(tag.tagTypeId)?.color ?? kDefaultTagTypeColor;

  /// Теги одного вида, по алфавиту.
  List<Tag> tagsOfType(String tagTypeId) {
    return List<Tag>.unmodifiable(
      _store._tags.where((Tag tag) => tag.tagTypeId == tagTypeId).toList()
        ..sort(
          (Tag a, Tag b) =>
              CatalogQueries.searchKey(a.name)
                  .compareTo(CatalogQueries.searchKey(b.name)),
        ),
    );
  }

  Tag addTag({required String tagTypeId, required String name}) {
    _requireTagType(tagTypeId);
    final String normalized = _store._requireText(name, 'название тега');
    if (_store._tags.any(
      (Tag tag) => tag.tagTypeId == tagTypeId && tag.name == normalized,
    )) {
      throw StateError('Тег «$normalized» уже есть в этом виде');
    }
    final DateTime now = DateTime.now();
    final Tag tag = Tag(
      id: _store._newId('tag'),
      tagTypeId: tagTypeId,
      name: normalized,
      createdAt: now,
      updatedAt: now,
    );
    _store._tags.add(tag);
    _store.notifyListeners();
    return tag;
  }

  void updateTag(Tag tag) {
    final int index = _store._tags.indexWhere((Tag t) => t.id == tag.id);
    if (index == -1) {
      throw StateError('Тег ${tag.id} не найден');
    }
    _requireTagType(tag.tagTypeId);
    final String normalized = _store._requireText(tag.name, 'название тега');
    if (_store._tags.any(
      (Tag t) =>
          t.id != tag.id &&
          t.tagTypeId == tag.tagTypeId &&
          t.name == normalized,
    )) {
      throw StateError('Тег «$normalized» уже есть в этом виде');
    }
    _store._tags[index] = tag.copyWith(name: normalized);
    _store.notifyListeners();
  }

  /// Удаляет тег и снимает его со всех вещей.
  CatalogUndo? removeTag(String id) {
    final CatalogData before = _store.snapshot();
    _store._tags.removeWhere((Tag tag) => tag.id == id);
    _stripTagsFromItems(<String>{id});
    _store.notifyListeners();
    return _store._recordUndo(before);
  }

  Tag? catalogTagById(String id) {
    for (final Tag tag in _store._tags) {
      if (tag.id == id) {
        return tag;
      }
    }
    return null;
  }

  /// Все теги каталога по алфавиту.
  List<Tag> get tags {
    final List<Tag> sorted = List<Tag>.of(_store._tags)
      ..sort((Tag a, Tag b) => a.name.compareTo(b.name));
    return List<Tag>.unmodifiable(sorted);
  }

  /// Полностью заменяет набор тегов у вещи.
  void setItemTags(String itemId, List<String> tagIds) {
    final int index = _store._items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    requireTags(tagIds);
    _store._items[index] = _store._items[index].copyWith(
      tagIds: normalizeTagIds(tagIds),
    );
    _store.notifyListeners();
  }

  /// Проверяет, что теги существуют и что у вещи не больше одного тега вида.
  void requireTags(List<String> tagIds) {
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

  List<String> normalizeTagIds(List<String> tagIds) {
    final List<String> result = <String>[];
    for (final String tagId in tagIds) {
      if (!result.contains(tagId)) {
        result.add(tagId);
      }
    }
    return List<String>.unmodifiable(result);
  }

  void _requireTagType(String tagTypeId) {
    if (tagTypeById(tagTypeId) == null) {
      throw StateError('Вид тегов $tagTypeId не найден');
    }
  }

  void _stripTagsFromItems(Set<String> tagIds) {
    if (tagIds.isEmpty) {
      return;
    }
    for (int i = 0; i < _store._items.length; i++) {
      final Item item = _store._items[i];
      if (item.tagIds.any(tagIds.contains)) {
        _store._items[i] = item.copyWith(
          tagIds: item.tagIds
              .where((String id) => !tagIds.contains(id))
              .toList(growable: false),
        );
      }
    }
  }
}
