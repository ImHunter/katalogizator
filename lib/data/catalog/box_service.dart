part of '../catalog_store.dart';

/// Коробки: создание, изменение, удаление и привязка к якорю.
class CatalogBoxService {
  CatalogBoxService(this._store);

  final CatalogStore _store;

  /// Создаёт коробку. Якорь необязателен: коробка без якоря допустима.
  Box addBox({
    required String name,
    String? nfcUid,
    String? anchorId,
    String description = '',
  }) {
    final String cleanName = _store._requireText(name, 'наименование коробки');
    final String? cleanUid = _store._cleanUid(nfcUid);
    _store._requireAnchor(anchorId);
    _store._nfcService.requireUniqueUid(cleanUid);
    final DateTime now = DateTime.now();
    final Box box = Box(
      id: _store._newId('box'),
      name: cleanName,
      description: description.trim(),
      nfcUid: cleanUid,
      anchorId: anchorId,
      createdAt: now,
      updatedAt: now,
    );
    _store._boxes.add(box);
    _store.notifyListeners();
    return box;
  }

  /// Обновляет коробку. Наименование не пустое, NFC-код уникален,
  /// якорь существует.
  void updateBox(Box box) {
    final int index = _store._boxes.indexWhere((Box b) => b.id == box.id);
    if (index == -1) {
      throw StateError('Коробка ${box.id} не найдена');
    }
    final String cleanName = _store._requireText(
      box.name,
      'наименование коробки',
    );
    final String? cleanUid = _store._cleanUid(box.nfcUid);
    _store._nfcService.requireUniqueUid(cleanUid, exceptId: box.id);
    _store._requireAnchor(box.anchorId);
    _store._boxes[index] = box.copyWith(
      name: cleanName,
      nfcUid: cleanUid,
      clearNfcUid: cleanUid == null,
    );
    _store.notifyListeners();
  }

  /// Удаляет коробку. Вещи остаются без коробки, но сохраняют её якорь как
  /// ручной — «удержать хоть что-то» (FR-169).
  Future<CatalogUndo?> removeBox(String id) async {
    final Box? box = _store.boxById(id);
    if (box == null) {
      return null;
    }
    await _store._photoService.hydratePhotos(box);
    final CatalogData before = _store.snapshot();
    final String? preservedAnchorId = _store._liveAnchorOfBox(id);
    _store._boxes.removeWhere((Box b) => b.id == id);
    _store._detachBoxLinks(
      id,
      DateTime.now(),
      preservedAnchorId: preservedAnchorId,
    );
    _store.notifyListeners();
    return _store._recordUndo(before);
  }

  /// Устанавливает якорь коробки. `null` — «Без якоря».
  ///
  /// Вещи, лежащие в коробке, показывают новый якорь как вычисляемый:
  /// отдельной записи у вещи нет.
  CatalogUndo? setBoxAnchor(String boxId, String? anchorId) {
    _store._requireAnchor(anchorId);
    final int index = _store._boxes.indexWhere((Box b) => b.id == boxId);
    if (index == -1) {
      throw StateError('Коробка $boxId не найдена');
    }
    if (_store._boxes[index].anchorId == anchorId) {
      return null;
    }
    final CatalogData before = _store.snapshot();
    _store._boxes[index] = _store._boxes[index].copyWith(
      anchorId: anchorId,
      clearAnchor: anchorId == null,
    );
    _store.notifyListeners();
    return _store._recordUndo(before);
  }

  /// Коробки якоря по NFC-коду; коробки без метки идут в конце.
  List<Box> boxesInAnchor(String anchorId) {
    final List<Box> sorted =
        _store._boxes.where((Box box) => box.anchorId == anchorId).toList()
          ..sort((Box a, Box b) => _store._compareUids(a.nfcUid, b.nfcUid));
    return List<Box>.unmodifiable(sorted);
  }
}
