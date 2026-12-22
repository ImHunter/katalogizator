part of '../catalog_store.dart';

/// Якоря: создание, изменение, удаление, соседство и превращения.
class CatalogAnchorService {
  CatalogAnchorService(this._store);

  final CatalogStore _store;

  /// Создаёт якорь. NFC-код необязателен; если задан — уникален среди
  /// якорей и коробок.
  Anchor addAnchor({
    required String name,
    String? nfcUid,
    String description = '',
  }) {
    final String cleanName = _store._requireText(name, 'наименование якоря');
    final String? cleanUid = _store._cleanUid(nfcUid);
    _store._nfcService.requireUniqueUid(cleanUid);
    final DateTime now = DateTime.now();
    final Anchor anchor = Anchor(
      id: _store._newId('anchor'),
      name: cleanName,
      description: description.trim(),
      nfcUid: cleanUid,
      createdAt: now,
      updatedAt: now,
    );
    _store._anchors.add(anchor);
    _store.notifyListeners();
    return anchor;
  }

  /// Обновляет якорь. Наименование не пустое, NFC-код уникален.
  void updateAnchor(Anchor anchor) {
    final int index = _store._anchors.indexWhere(
      (Anchor a) => a.id == anchor.id,
    );
    if (index == -1) {
      throw StateError('Якорь ${anchor.id} не найден');
    }
    final String cleanName = _store._requireText(
      anchor.name,
      'наименование якоря',
    );
    final String? cleanUid = _store._cleanUid(anchor.nfcUid);
    _store._nfcService.requireUniqueUid(cleanUid, exceptId: anchor.id);
    _store._anchors[index] = anchor.copyWith(
      name: cleanName,
      nfcUid: cleanUid,
      clearNfcUid: cleanUid == null,
    );
    _store.notifyListeners();
  }

  /// Удаляет якорь.
  ///
  /// Связанные коробки остаются, но без якоря; вещи, привязанные прямо
  /// к якорю, тоже теряют привязку. Из соседей других якорей он убирается.
  Future<CatalogUndo?> removeAnchor(String id) async {
    final Anchor? anchor = _store.anchorById(id);
    if (anchor == null) {
      return null;
    }
    await _store._photoService.hydratePhotos(anchor);
    final CatalogData before = _store.snapshot();
    _store._anchors.removeWhere((Anchor a) => a.id == id);
    final DateTime now = DateTime.now();
    _dropAnchorNeighbors(id, now);
    _detachAnchorLinks(id, now);
    _store.notifyListeners();
    return _store._recordUndo(before);
  }

  /// Превращает якорь в коробку с тем же идентификатором и NFC-кодом.
  ///
  /// Коробка получается пустой: фотографии удаляются, наполнять её нужно заново.
  /// Что происходит со связями:
  /// - соседство якоря исчезает: у коробки соседей нет, другие якоря
  ///   убирают его из своих списков;
  /// - коробки, которые ссылались на этот якорь, остаются без якоря;
  /// - вещи, привязанные прямо к якорю, остаются без привязки.
  Box convertAnchorToBox(String anchorId) {
    final Anchor? anchor = _store.anchorById(anchorId);
    if (anchor == null) {
      throw StateError('Якорь $anchorId не найден');
    }
    final DateTime now = DateTime.now();
    final Box box = Box(
      id: anchor.id,
      name: anchor.name,
      description: anchor.description,
      nfcUid: anchor.nfcUid,
      createdAt: anchor.createdAt,
      updatedAt: now,
    );
    _store._anchors.removeWhere((Anchor a) => a.id == anchorId);
    _dropAnchorNeighbors(anchorId, now);
    _detachAnchorLinks(anchorId, now);
    _store._boxes.add(box);
    _store.notifyListeners();
    return box;
  }

  /// Превращает коробку в якорь с тем же идентификатором и NFC-кодом.
  ///
  /// Якорь получается пустым: фотографии удаляются, соседей нет.
  /// Вещи, лежавшие в коробке, остаются без привязки — коробки больше нет.
  Anchor convertBoxToAnchor(String boxId) {
    final Box? box = _store.boxById(boxId);
    if (box == null) {
      throw StateError('Коробка $boxId не найдена');
    }
    final DateTime now = DateTime.now();
    final Anchor anchor = Anchor(
      id: box.id,
      name: box.name,
      description: box.description,
      nfcUid: box.nfcUid,
      createdAt: box.createdAt,
      updatedAt: now,
    );
    _store._boxes.removeWhere((Box b) => b.id == boxId);
    _store._detachBoxLinks(boxId, now);
    _store._anchors.add(anchor);
    _store.notifyListeners();
    return anchor;
  }

  /// Полностью заменяет соседей якоря. Связи симметричны.
  void setNeighbors(String anchorId, List<String> neighborIds) {
    final Anchor? anchor = _store.anchorById(anchorId);
    if (anchor == null) {
      throw StateError('Якорь $anchorId не найден');
    }
    final Set<String> next = neighborIds.toSet()..remove(anchorId);
    for (final String neighborId in next) {
      if (_store.anchorById(neighborId) == null) {
        throw StateError('Якорь $neighborId не найден');
      }
    }
    final Set<String> current = anchor.neighborIds.toSet();
    final DateTime now = DateTime.now();

    for (final String removed in current.difference(next)) {
      final Anchor? other = _store.anchorById(removed);
      if (other != null) {
        _replaceAnchor(
          other.copyWith(
            neighborIds: other.neighborIds
                .where((String n) => n != anchorId)
                .toList(growable: false),
            updatedAt: now,
          ),
        );
      }
    }
    for (final String added in next.difference(current)) {
      final Anchor other = _store.anchorById(added)!;
      if (!other.neighborIds.contains(anchorId)) {
        _replaceAnchor(
          other.copyWith(
            neighborIds: <String>[...other.neighborIds, anchorId],
            updatedAt: now,
          ),
        );
      }
    }
    _replaceAnchor(
      anchor.copyWith(
        neighborIds: next.toList(growable: false),
        updatedAt: now,
      ),
    );
    _store.notifyListeners();
  }

  /// Убирает якорь из соседних списков других якорей.
  void _dropAnchorNeighbors(String anchorId, DateTime now) {
    for (int i = 0; i < _store._anchors.length; i++) {
      final Anchor other = _store._anchors[i];
      if (other.neighborIds.contains(anchorId)) {
        _store._anchors[i] = other.copyWith(
          neighborIds: other.neighborIds
              .where((String n) => n != anchorId)
              .toList(growable: false),
          updatedAt: now,
        );
      }
    }
  }

  /// Отвязывает от якоря коробки и вещи, которые на него ссылались.
  void _detachAnchorLinks(String anchorId, DateTime now) {
    for (int i = 0; i < _store._boxes.length; i++) {
      if (_store._boxes[i].anchorId == anchorId) {
        _store._boxes[i] = _store._boxes[i].copyWith(
          clearAnchor: true,
          updatedAt: now,
        );
      }
    }
    for (int i = 0; i < _store._items.length; i++) {
      if (_store._items[i].anchorId == anchorId) {
        _store._items[i] = _store._items[i].copyWith(
          clearAnchor: true,
          updatedAt: now,
        );
      }
    }
  }

  void _replaceAnchor(Anchor anchor) {
    final int index = _store._anchors.indexWhere(
      (Anchor a) => a.id == anchor.id,
    );
    if (index != -1) {
      _store._anchors[index] = anchor;
    }
  }
}
