part of '../catalog_store.dart';

/// Вещи: создание, изменение, привязка к коробке/якорю и удаление.
class CatalogItemService {
  CatalogItemService(this._store);

  final CatalogStore _store;

  /// Создаёт вещь. Коробка и якорь взаимоисключающие.
  Item addItem({
    required String name,
    String? boxId,
    String? anchorId,
    String description = '',
    List<ItemPhoto> photos = const <ItemPhoto>[],
    List<String> tagIds = const <String>[],
  }) {
    _requireSingleBinding(boxId, anchorId);
    _store._tagService.requireTags(tagIds);
    final DateTime now = DateTime.now();
    final Item item = Item(
      id: _store._newId('item'),
      name: _store._requireText(name, 'название вещи'),
      description: description.trim(),
      boxId: boxId,
      anchorId: anchorId,
      photos: List<ItemPhoto>.unmodifiable(photos),
      tagIds: _store._tagService.normalizeTagIds(tagIds),
      createdAt: now,
      updatedAt: now,
    );
    _store._items.add(item);
    _store.notifyListeners();
    return item;
  }

  void updateItem(Item item) {
    final int index = _store._items.indexWhere((Item i) => i.id == item.id);
    if (index == -1) {
      throw StateError('Вещь ${item.id} не найдена');
    }
    _requireSingleBinding(item.boxId, item.anchorId);
    _store._tagService.requireTags(item.tagIds);
    _store._items[index] = item.copyWith(
      photos: List<ItemPhoto>.unmodifiable(item.photos),
      tagIds: _store._tagService.normalizeTagIds(item.tagIds),
    );
    _store.notifyListeners();
  }

  /// Выбирает или снимает коробку вещи.
  ///
  /// При выборе коробки ручной якорь снимается: якорь вещи теперь берётся из
  /// коробки. `null` — «Без коробки»: коробка снимается, а её якорь
  /// сохраняется у вещи как ручной.
  CatalogUndo? setItemBox(String itemId, String? boxId) {
    _store._requireBox(boxId);
    final int index = _store._items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    final Item current = _store._items[index];
    if (boxId != null) {
      if (current.boxId == boxId && current.anchorId == null) {
        return null;
      }
      return _replaceItemForUndo(
        index,
        current.copyWith(boxId: boxId, clearAnchor: true),
      );
    } else {
      final String? oldBoxId = current.boxId;
      if (oldBoxId == null) {
        return null;
      }
      final String? boxAnchorId = _store._liveAnchorOfBox(oldBoxId);
      return _replaceItemForUndo(
        index,
        current.copyWith(
          clearBox: true,
          anchorId: boxAnchorId,
          clearAnchor: boxAnchorId == null,
        ),
      );
    }
  }

  /// Выбирает или снимает якорь вещи.
  ///
  /// Если у вещи есть коробка с тем же якорем, ничего не меняется: коробка
  /// остаётся. Если у коробки якоря нет, якорь записывается коробке, а вещь
  /// остаётся в ней (FR-173). Иначе коробка снимается, а якорь записывается
  /// как ручной. `null` — «Без якоря»: коробка и ручной якорь снимаются.
  CatalogUndo? setItemAnchor(String itemId, String? anchorId) {
    _store._requireAnchor(anchorId);
    final int index = _store._items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    final Item current = _store._items[index];
    if (anchorId == null) {
      if (current.boxId == null && current.anchorId == null) {
        return null;
      }
      return _replaceItemForUndo(
        index,
        current.copyWith(clearAnchor: true, clearBox: current.boxId != null),
      );
    }
    if (current.boxId != null) {
      final Box? box = _store.boxById(current.boxId!);
      if (box == null) {
        return _replaceItemForUndo(
          index,
          current.copyWith(anchorId: anchorId, clearBox: true),
        );
      }
      if (box.anchorId == anchorId) {
        return null;
      }
      if (box.anchorId == null) {
        return _store.setBoxAnchor(box.id, anchorId);
      }
      return _replaceItemForUndo(
        index,
        current.copyWith(anchorId: anchorId, clearBox: true),
      );
    }
    if (current.anchorId == anchorId) {
      return null;
    }
    return _replaceItemForUndo(index, current.copyWith(anchorId: anchorId));
  }

  /// Заменяет вещь в списке и возвращает отмену этой правки (FR-32).
  CatalogUndo? _replaceItemForUndo(int index, Item updated) {
    final CatalogData before = _store.snapshot();
    _store._items[index] = updated;
    _store.notifyListeners();
    return _store._recordUndo(before);
  }

  /// Привязывает вещь по UID отсканированной метки.
  ///
  /// Работает без подтверждений. Метка коробки привязывает вещь к коробке,
  /// метка якоря — к якорю; привязка, которая была, затирается. Якорь,
  /// совпадающий с якорем коробки, оставляет коробку (FR-106).
  CatalogUndo? bindItemByNfcUid(String itemId, String uid) {
    final String cleanUid = uid.trim();
    final Box? box = _store.boxByNfcUid(cleanUid);
    if (box != null) {
      return setItemBox(itemId, box.id);
    }
    final Anchor? anchor = _store.anchorByNfcUid(cleanUid);
    if (anchor != null) {
      return setItemAnchor(itemId, anchor.id);
    }
    throw StateError('Метка $cleanUid не найдена');
  }

  Future<CatalogUndo?> removeItem(String id) async {
    final Item? item = _store.itemById(id);
    if (item == null) {
      return null;
    }
    await _store._photoService.hydratePhotos(item);
    final CatalogData before = _store.snapshot();
    _store._items.removeWhere((Item item) => item.id == id);
    _store.notifyListeners();
    return _store._recordUndo(before);
  }

  /// Коробка и якорь взаимоисключающие; ссылки должны существовать.
  void _requireSingleBinding(String? boxId, String? anchorId) {
    if (boxId != null && anchorId != null) {
      throw StateError('Вещь привязывается либо к коробке, либо к якорю');
    }
    _store._requireBox(boxId);
    _store._requireAnchor(anchorId);
  }
}
