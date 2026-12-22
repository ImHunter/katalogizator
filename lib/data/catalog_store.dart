import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/tag_colors.dart';
import 'catalog_undo.dart';
import 'models/anchor.dart';
import 'models/box.dart';
import 'models/entity.dart';
import 'models/item.dart';
import 'models/item_photo.dart';
import 'models/nfc_entity.dart';
import 'models/tag.dart';
import 'models/tag_type.dart';
import 'db/catalog_persistence.dart';

/// Хранилище каталога: якоря, коробки, вещи, виды тегов и теги.
///
/// Якорь, коробка и вещь — наследники [Entity]. NFC-код есть только у якоря
/// и коробки, и он уникален среди них. Держит данные в памяти.
class CatalogStore extends ChangeNotifier {
  CatalogStore({
    List<Anchor>? anchors,
    List<Box>? boxes,
    List<Item>? items,
    List<TagType>? tagTypes,
    List<Tag>? tags,
    CatalogPersistence? persistence,
    Duration retryBaseDelay = const Duration(seconds: 1),
    // ignore: prefer_initializing_formals
  }) : _persistence = persistence,
       // ignore: prefer_initializing_formals
       _retryBaseDelay = retryBaseDelay {
    if (anchors != null) {
      _anchors.addAll(anchors);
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

  final List<Anchor> _anchors = <Anchor>[];
  final List<Box> _boxes = <Box>[];
  final List<Item> _items = <Item>[];
  final List<TagType> _tagTypes = <TagType>[];
  final List<Tag> _tags = <Tag>[];
  final CatalogPersistence? _persistence;
  final Duration _retryBaseDelay;
  final Map<String, Uint8List> _photoBytesCache = <String, Uint8List>{};
  int _idCounter = 0;

  /// Очередь записи: изменения склеиваются в последний снимок.
  Future<void> _pendingSave = Future<void>.value();
  bool _saveScheduled = false;
  bool _dirty = false;
  bool _loading = false;
  Timer? _retryTimer;
  int _retryAttempt = 0;

  /// Поколение каталога: меняется при загрузке и замене целиком, чтобы
  /// старые снэкбары «Отменить» не откатывали уже другой каталог.
  int _generation = 0;

  /// Читает каталог из базы. Вызывается до `runApp`.
  Future<void> load() async {
    final CatalogPersistence? persistence = _persistence;
    if (persistence == null) {
      return;
    }
    _generation++;
    _loading = true;
    try {
      final CatalogData data = await persistence.load();
      _anchors
        ..clear()
        ..addAll(data.anchors);
      _boxes
        ..clear()
        ..addAll(data.boxes);
      _items
        ..clear()
        ..addAll(data.items);
      _tagTypes
        ..clear()
        ..addAll(data.tagTypes);
      _tags
        ..clear()
        ..addAll(data.tags);
      _photoBytesCache.clear();
      // Чиним то, что могло остаться от старых версий или сбоев.
      repairIntegrity();
    } finally {
      _loading = false;
    }
    _lastSaveError = null;
    _resetSaveRetry();
    // Загрузка не повод сохранять то же самое обратно.
    super.notifyListeners();
  }

  /// Снимок текущего состояния каталога (без сортировок для показа).
  CatalogData snapshot() => CatalogData(
    anchors: List<Anchor>.of(_anchors),
    boxes: List<Box>.of(_boxes),
    items: List<Item>.of(_items),
    tagTypes: List<TagType>.of(_tagTypes),
    tags: List<Tag>.of(_tags),
  );

  /// Заменяет весь каталог снимком [data] и сохраняет его.
  ///
  /// Сначала снимок пишется в базу одной транзакцией: при ошибке памяти
  /// каталог не меняется. Метод нужен импорту резервной копии.
  Future<void> replaceAll(CatalogData data) async {
    await flush();
    final CatalogPersistence? persistence = _persistence;
    if (persistence != null) {
      await persistence.save(data);
    }
    _loading = true;
    try {
      _anchors
        ..clear()
        ..addAll(data.anchors);
      _boxes
        ..clear()
        ..addAll(data.boxes);
      _items
        ..clear()
        ..addAll(data.items);
      _tagTypes
        ..clear()
        ..addAll(data.tagTypes);
      _tags
        ..clear()
        ..addAll(data.tags);
      _photoBytesCache.clear();
    } finally {
      _loading = false;
    }
    _generation++;
    _lastSaveError = null;
    _resetSaveRetry();
    super.notifyListeners();
  }

  /// Дожидается записи всех изменений. Нужно при сворачивании приложения.
  Future<void> flush() async {
    while (true) {
      final Future<void> pending = _pendingSave;
      await pending;
      if (!_saveScheduled && !_dirty) {
        return;
      }
    }
  }

  /// Повторяет запись текущего состояния после ошибки сохранения.
  Future<void> retrySave() async {
    if (_persistence == null) {
      return;
    }
    _retryTimer?.cancel();
    _retryTimer = null;
    _dirty = true;
    if (!_saveScheduled) {
      _saveScheduled = true;
      _pendingSave = _pendingSave.then((_) => _drainSaves());
    }
    await flush();
  }

  /// Запоминает состояние [before] и возвращает отмену действия (FR-32).
  ///
  /// Если с момента снимка ничего не изменилось, возвращает `null`. Отмена
  /// действует, пока каталог не загружен заново и не заменён импортом, и
  /// восстанавливает только то, что изменило действие.
  CatalogUndo? _recordUndo(CatalogData before) {
    final CatalogData after = snapshot();
    if (_sameSnapshot(before, after)) {
      return null;
    }
    final int generation = _generation;
    return CatalogUndo(() {
      if (generation != _generation) {
        return false;
      }
      _restoreSnapshot(before, after);
      notifyListeners();
      return true;
    });
  }

  /// Сравнивает снимки по ссылкам: модели неизменяемы, поэтому правка всегда
  /// даёт новый объект, а неизменённые остаются теми же.
  bool _sameSnapshot(CatalogData a, CatalogData b) {
    bool same<T>(List<T> first, List<T> second) {
      if (first.length != second.length) {
        return false;
      }
      for (int i = 0; i < first.length; i++) {
        if (!identical(first[i], second[i])) {
          return false;
        }
      }
      return true;
    }

    return same(a.anchors, b.anchors) &&
        same(a.boxes, b.boxes) &&
        same(a.items, b.items) &&
        same(a.tagTypes, b.tagTypes) &&
        same(a.tags, b.tags);
  }

  /// Возвращает в текущий каталог только то, что изменило действие.
  ///
  /// Правки других сущностей, сделанные после него, сохраняются.
  void _restoreSnapshot(CatalogData before, CatalogData after) {
    _restoreList<Anchor>(
      _anchors,
      before.anchors,
      after.anchors,
      (Anchor anchor) => anchor.id,
    );
    _restoreList<Box>(_boxes, before.boxes, after.boxes, (Box box) => box.id);
    _restoreList<Item>(
      _items,
      before.items,
      after.items,
      (Item item) => item.id,
    );
    _restoreList<TagType>(
      _tagTypes,
      before.tagTypes,
      after.tagTypes,
      (TagType type) => type.id,
    );
    _restoreList<Tag>(_tags, before.tags, after.tags, (Tag tag) => tag.id);
  }

  /// Откатывает одну коллекцию: убирает добавленное действием и возвращает
  /// изменённое или удалённое на прежние места.
  void _restoreList<T>(
    List<T> target,
    List<T> before,
    List<T> after,
    String Function(T value) idOf,
  ) {
    final Set<String> beforeIds = <String>{
      for (final T value in before) idOf(value),
    };
    for (final T value in after) {
      final String id = idOf(value);
      if (!beforeIds.contains(id)) {
        target.removeWhere((T item) => idOf(item) == id);
      }
    }
    final Map<String, T> afterById = <String, T>{
      for (final T value in after) idOf(value): value,
    };
    for (int index = 0; index < before.length; index++) {
      final T old = before[index];
      final String id = idOf(old);
      final T? currentAfter = afterById[id];
      if (currentAfter == null) {
        if (!target.any((T item) => idOf(item) == id)) {
          final int insertAt = index < target.length ? index : target.length;
          target.insert(insertAt, old);
        }
      } else if (!identical(old, currentAfter)) {
        final int currentIndex = target.indexWhere(
          (T item) => idOf(item) == id,
        );
        if (currentIndex == -1) {
          final int insertAt = index < target.length ? index : target.length;
          target.insert(insertAt, old);
        } else {
          target[currentIndex] = old;
        }
      }
    }
  }

  /// Каждое изменение уведомляет слушателей и помечает каталог грязным.
  ///
  /// Пока идёт запись, новые изменения не создают отдельные снимки: после
  /// завершения текущей записи сохраняется только самый свежий. Так экран
  /// остаётся синхронным, а серия быстрых правок не раздувает очередь.
  /// Ошибка записи не рвёт очередь: она запоминается в [lastSaveError],
  /// а следующие изменения продолжают выполняться.
  @override
  void notifyListeners() {
    super.notifyListeners();
    final CatalogPersistence? persistence = _persistence;
    if (persistence == null || _loading) {
      return;
    }
    _dirty = true;
    if (_saveScheduled) {
      return;
    }
    _saveScheduled = true;
    _pendingSave = _pendingSave.then((_) => _drainSaves());
  }

  /// Сохраняет самый свежий снимок, пока каталог меняется.
  Future<void> _drainSaves() async {
    final CatalogPersistence? persistence = _persistence;
    try {
      while (_dirty && persistence != null) {
        _dirty = false;
        await _saveSnapshot(persistence, snapshot());
      }
    } finally {
      _saveScheduled = false;
    }
  }

  /// Последняя ошибка записи в базу; `null` — всё сохранилось.
  Object? get lastSaveError => _lastSaveError;
  Object? _lastSaveError;

  Future<void> _saveSnapshot(
    CatalogPersistence persistence,
    CatalogData snapshot,
  ) async {
    try {
      await persistence.save(snapshot);
      _markSaveSucceeded();
    } catch (error, stackTrace) {
      final bool hadError = _lastSaveError != null;
      _lastSaveError = error;
      debugPrint('Не удалось сохранить каталог: $error\n$stackTrace');
      if (!hadError) {
        super.notifyListeners();
      }
      _scheduleSaveRetry();
    }
  }

  void _markSaveSucceeded() {
    final bool hadError = _lastSaveError != null;
    _lastSaveError = null;
    _resetSaveRetry();
    if (hadError) {
      super.notifyListeners();
    }
  }

  void _resetSaveRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryAttempt = 0;
  }

  void _scheduleSaveRetry() {
    if (_retryTimer != null || _persistence == null) {
      return;
    }
    final int exponent = _retryAttempt < 5 ? _retryAttempt : 5;
    final Duration delay = _retryBaseDelay * (1 << exponent);
    _retryAttempt++;
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      if (_lastSaveError == null) {
        return;
      }
      _dirty = true;
      if (!_saveScheduled) {
        _saveScheduled = true;
        _pendingSave = _pendingSave.then((_) => _drainSaves());
      }
    });
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    _retryTimer = null;
    super.dispose();
  }

  // --- Якоря ---------------------------------------------------------------

  /// Все якоря по NFC-коду; якоря без метки идут в конце.
  List<Anchor> get anchors {
    final List<Anchor> sorted = List<Anchor>.of(_anchors)
      ..sort((Anchor a, Anchor b) => _compareUids(a.nfcUid, b.nfcUid));
    return List<Anchor>.unmodifiable(sorted);
  }

  Anchor? anchorById(String id) {
    for (final Anchor anchor in _anchors) {
      if (anchor.id == id) {
        return anchor;
      }
    }
    return null;
  }

  Anchor? anchorByNfcUid(String uid) {
    final String cleanUid = uid.trim();
    for (final Anchor anchor in _anchors) {
      if (anchor.nfcUid == cleanUid) {
        return anchor;
      }
    }
    return null;
  }

  /// Создаёт якорь. NFC-код необязателен; если задан — уникален среди
  /// якорей и коробок.
  Anchor addAnchor({
    required String name,
    String? nfcUid,
    String description = '',
  }) {
    final String cleanName = _requireText(name, 'наименование якоря');
    final String? cleanUid = _cleanUid(nfcUid);
    _requireUniqueUid(cleanUid);
    final DateTime now = DateTime.now();
    final Anchor anchor = Anchor(
      id: _newId('anchor'),
      name: cleanName,
      description: description.trim(),
      nfcUid: cleanUid,
      createdAt: now,
      updatedAt: now,
    );
    _anchors.add(anchor);
    notifyListeners();
    return anchor;
  }

  /// Обновляет якорь. Наименование не пустое, NFC-код уникален.
  void updateAnchor(Anchor anchor) {
    final int index = _anchors.indexWhere((Anchor a) => a.id == anchor.id);
    if (index == -1) {
      throw StateError('Якорь ${anchor.id} не найден');
    }
    final String cleanName = _requireText(anchor.name, 'наименование якоря');
    final String? cleanUid = _cleanUid(anchor.nfcUid);
    _requireUniqueUid(cleanUid, exceptId: anchor.id);
    _anchors[index] = anchor.copyWith(
      name: cleanName,
      nfcUid: cleanUid,
      clearNfcUid: cleanUid == null,
    );
    notifyListeners();
  }

  /// Удаляет якорь.
  ///
  /// Связанные коробки остаются, но без якоря; вещи, привязанные прямо
  /// к якорю, тоже теряют привязку. Из соседей других якорей он убирается.
  Future<CatalogUndo?> removeAnchor(String id) async {
    final Anchor? anchor = anchorById(id);
    if (anchor == null) {
      return null;
    }
    await _hydratePhotos(anchor);
    final CatalogData before = snapshot();
    _anchors.removeWhere((Anchor a) => a.id == id);
    final DateTime now = DateTime.now();
    _dropAnchorNeighbors(id, now);
    _detachAnchorLinks(id, now);
    notifyListeners();
    return _recordUndo(before);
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
    final Anchor? anchor = anchorById(anchorId);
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
    _anchors.removeWhere((Anchor a) => a.id == anchorId);
    _dropAnchorNeighbors(anchorId, now);
    _detachAnchorLinks(anchorId, now);
    _boxes.add(box);
    notifyListeners();
    return box;
  }

  /// Убирает якорь из соседних списков других якорей.
  void _dropAnchorNeighbors(String anchorId, DateTime now) {
    for (int i = 0; i < _anchors.length; i++) {
      final Anchor other = _anchors[i];
      if (other.neighborIds.contains(anchorId)) {
        _anchors[i] = other.copyWith(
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
    for (int i = 0; i < _boxes.length; i++) {
      if (_boxes[i].anchorId == anchorId) {
        _boxes[i] = _boxes[i].copyWith(clearAnchor: true, updatedAt: now);
      }
    }
    for (int i = 0; i < _items.length; i++) {
      if (_items[i].anchorId == anchorId) {
        _items[i] = _items[i].copyWith(clearAnchor: true, updatedAt: now);
      }
    }
  }

  /// Отвязывает от коробки вещи, которые в ней лежали.
  ///
  /// [preservedAnchorId] — якорь удаляемой коробки: его вещи забирают себе как
  /// ручной. При превращении коробки в якорь якорь не сохраняется (FR-116).
  void _detachBoxLinks(
    String boxId,
    DateTime now, {
    String? preservedAnchorId,
  }) {
    for (int i = 0; i < _items.length; i++) {
      if (_items[i].boxId == boxId) {
        _items[i] = _items[i].copyWith(
          clearBox: true,
          anchorId: preservedAnchorId,
          clearAnchor: preservedAnchorId == null,
          updatedAt: now,
        );
      }
    }
  }

  /// Превращает коробку в якорь с тем же идентификатором и NFC-кодом.
  ///
  /// Якорь получается пустым: фотографии удаляются, соседей нет.
  /// Вещи, лежавшие в коробке, остаются без привязки — коробки больше нет.
  Anchor convertBoxToAnchor(String boxId) {
    final Box? box = boxById(boxId);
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
    _boxes.removeWhere((Box b) => b.id == boxId);
    _detachBoxLinks(boxId, now);
    _anchors.add(anchor);
    notifyListeners();
    return anchor;
  }

  /// Полностью заменяет соседей якоря. Связи симметричны.
  void setNeighbors(String anchorId, List<String> neighborIds) {
    final Anchor? anchor = anchorById(anchorId);
    if (anchor == null) {
      throw StateError('Якорь $anchorId не найден');
    }
    final Set<String> next = neighborIds.toSet()..remove(anchorId);
    for (final String neighborId in next) {
      if (anchorById(neighborId) == null) {
        throw StateError('Якорь $neighborId не найден');
      }
    }
    final Set<String> current = anchor.neighborIds.toSet();
    final DateTime now = DateTime.now();

    for (final String removed in current.difference(next)) {
      final Anchor? other = anchorById(removed);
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
      final Anchor other = anchorById(added)!;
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
    notifyListeners();
  }

  /// Соседи якоря.
  List<Anchor> neighborsOf(String anchorId) {
    final Anchor? anchor = anchorById(anchorId);
    if (anchor == null) {
      return const <Anchor>[];
    }
    final List<Anchor> result = <Anchor>[];
    for (final String neighborId in anchor.neighborIds) {
      final Anchor? neighbor = anchorById(neighborId);
      if (neighbor != null) {
        result.add(neighbor);
      }
    }
    return List<Anchor>.unmodifiable(result);
  }

  /// Отношение якоря к цели поиска: цель, сосед или чужой.
  GeoTagRelation relationTo(String anchorId, String targetAnchorId) {
    if (anchorId == targetAnchorId) {
      return GeoTagRelation.target;
    }
    final Anchor? target = anchorById(targetAnchorId);
    if (target != null && target.neighborIds.contains(anchorId)) {
      return GeoTagRelation.neighbor;
    }
    return GeoTagRelation.other;
  }

  void _replaceAnchor(Anchor anchor) {
    final int index = _anchors.indexWhere((Anchor a) => a.id == anchor.id);
    if (index != -1) {
      _anchors[index] = anchor;
    }
  }

  // --- Коробки -------------------------------------------------------------

  /// Все коробки по NFC-коду; коробки без метки идут в конце.
  List<Box> get boxes {
    final List<Box> sorted = List<Box>.of(_boxes)
      ..sort((Box a, Box b) => _compareUids(a.nfcUid, b.nfcUid));
    return List<Box>.unmodifiable(sorted);
  }

  Box? boxById(String id) {
    for (final Box box in _boxes) {
      if (box.id == id) {
        return box;
      }
    }
    return null;
  }

  Box? boxByNfcUid(String uid) {
    final String cleanUid = uid.trim();
    for (final Box box in _boxes) {
      if (box.nfcUid == cleanUid) {
        return box;
      }
    }
    return null;
  }

  /// Создаёт коробку. Якорь необязателен: коробка без якоря допустима.
  Box addBox({
    required String name,
    String? nfcUid,
    String? anchorId,
    String description = '',
  }) {
    final String cleanName = _requireText(name, 'наименование коробки');
    final String? cleanUid = _cleanUid(nfcUid);
    _requireAnchor(anchorId);
    _requireUniqueUid(cleanUid);
    final DateTime now = DateTime.now();
    final Box box = Box(
      id: _newId('box'),
      name: cleanName,
      description: description.trim(),
      nfcUid: cleanUid,
      anchorId: anchorId,
      createdAt: now,
      updatedAt: now,
    );
    _boxes.add(box);
    notifyListeners();
    return box;
  }

  /// Обновляет коробку. Наименование не пустое, NFC-код уникален,
  /// якорь существует.
  void updateBox(Box box) {
    final int index = _boxes.indexWhere((Box b) => b.id == box.id);
    if (index == -1) {
      throw StateError('Коробка ${box.id} не найдена');
    }
    final String cleanName = _requireText(box.name, 'наименование коробки');
    final String? cleanUid = _cleanUid(box.nfcUid);
    _requireUniqueUid(cleanUid, exceptId: box.id);
    _requireAnchor(box.anchorId);
    _boxes[index] = box.copyWith(
      name: cleanName,
      nfcUid: cleanUid,
      clearNfcUid: cleanUid == null,
    );
    notifyListeners();
  }

  /// Удаляет коробку. Вещи остаются без коробки, но сохраняют её якорь как
  /// ручной — «удержать хоть что-то» (FR-169).
  Future<CatalogUndo?> removeBox(String id) async {
    final Box? box = boxById(id);
    if (box == null) {
      return null;
    }
    await _hydratePhotos(box);
    final CatalogData before = snapshot();
    final String? preservedAnchorId = _liveAnchorOfBox(id);
    _boxes.removeWhere((Box b) => b.id == id);
    _detachBoxLinks(id, DateTime.now(), preservedAnchorId: preservedAnchorId);
    notifyListeners();
    return _recordUndo(before);
  }

  /// Устанавливает якорь коробки. `null` — «Без якоря».
  ///
  /// Вещи, лежащие в коробке, показывают новый якорь как вычисляемый:
  /// отдельной записи у вещи нет.
  CatalogUndo? setBoxAnchor(String boxId, String? anchorId) {
    _requireAnchor(anchorId);
    final int index = _boxes.indexWhere((Box b) => b.id == boxId);
    if (index == -1) {
      throw StateError('Коробка $boxId не найдена');
    }
    if (_boxes[index].anchorId == anchorId) {
      return null;
    }
    final CatalogData before = snapshot();
    _boxes[index] = _boxes[index].copyWith(
      anchorId: anchorId,
      clearAnchor: anchorId == null,
    );
    notifyListeners();
    return _recordUndo(before);
  }

  /// Коробки якоря по NFC-коду; коробки без метки идут в конце.
  List<Box> boxesInAnchor(String anchorId) {
    final List<Box> sorted =
        _boxes.where((Box box) => box.anchorId == anchorId).toList()
          ..sort((Box a, Box b) => _compareUids(a.nfcUid, b.nfcUid));
    return List<Box>.unmodifiable(sorted);
  }

  /// Общий NFC-код уникален среди якорей и коробок; отсутствие кода — не код.
  void _requireUniqueUid(String? uid, {String? exceptId}) {
    if (uid == null) {
      return;
    }
    final bool taken =
        _anchors.any(
          (Anchor anchor) => anchor.id != exceptId && anchor.nfcUid == uid,
        ) ||
        _boxes.any((Box box) => box.id != exceptId && box.nfcUid == uid);
    if (taken) {
      throw StateError('Метка $uid уже есть в реестре');
    }
  }

  /// Сравнение NFC-кодов: заданные — по возрастанию, отсутствующие — в конце.
  int _compareUids(String? a, String? b) {
    if (a == null && b == null) {
      return 0;
    }
    if (a == null) {
      return 1;
    }
    if (b == null) {
      return -1;
    }
    return a.compareTo(b);
  }

  // --- Вещи ----------------------------------------------------------------

  /// Все вещи по алфавиту.
  List<Item> get items {
    final List<Item> sorted = List<Item>.of(_items)
      ..sort((Item a, Item b) => a.name.compareTo(b.name));
    return List<Item>.unmodifiable(sorted);
  }

  Item? itemById(String id) {
    for (final Item item in _items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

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
    _requireTags(tagIds);
    final DateTime now = DateTime.now();
    final Item item = Item(
      id: _newId('item'),
      name: _requireText(name, 'название вещи'),
      description: description.trim(),
      boxId: boxId,
      anchorId: anchorId,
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
    _requireSingleBinding(item.boxId, item.anchorId);
    _requireTags(item.tagIds);
    _items[index] = item.copyWith(
      photos: List<ItemPhoto>.unmodifiable(item.photos),
      tagIds: _normalizeTagIds(item.tagIds),
    );
    notifyListeners();
  }

  /// Выбирает или снимает коробку вещи.
  ///
  /// При выборе коробки ручной якорь снимается: якорь вещи теперь берётся из
  /// коробки. `null` — «Без коробки»: коробка снимается, а её якорь
  /// сохраняется у вещи как ручной.
  CatalogUndo? setItemBox(String itemId, String? boxId) {
    _requireBox(boxId);
    final int index = _items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    final Item current = _items[index];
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
      final String? boxAnchorId = _liveAnchorOfBox(oldBoxId);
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

  /// Якорь коробки, если он задан и существует; иначе `null`.
  String? _liveAnchorOfBox(String boxId) {
    final String? anchorId = boxById(boxId)?.anchorId;
    return anchorId != null && anchorById(anchorId) != null ? anchorId : null;
  }

  /// Выбирает или снимает якорь вещи.
  ///
  /// Если у вещи есть коробка с тем же якорем, ничего не меняется: коробка
  /// остаётся. Если у коробки якоря нет, якорь записывается коробке, а вещь
  /// остаётся в ней (FR-173). Иначе коробка снимается, а якорь записывается
  /// как ручной. `null` — «Без якоря»: коробка и ручной якорь снимаются.
  CatalogUndo? setItemAnchor(String itemId, String? anchorId) {
    _requireAnchor(anchorId);
    final int index = _items.indexWhere((Item i) => i.id == itemId);
    if (index == -1) {
      throw StateError('Вещь $itemId не найдена');
    }
    final Item current = _items[index];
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
      final Box? box = boxById(current.boxId!);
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
        return setBoxAnchor(box.id, anchorId);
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
    final CatalogData before = snapshot();
    _items[index] = updated;
    notifyListeners();
    return _recordUndo(before);
  }

  /// Привязывает вещь по UID отсканированной метки.
  ///
  /// Работает без подтверждений. Метка коробки привязывает вещь к коробке,
  /// метка якоря — к якорю; привязка, которая была, затирается. Якорь,
  /// совпадающий с якорем коробки, оставляет коробку (FR-106).
  CatalogUndo? bindItemByNfcUid(String itemId, String uid) {
    final String cleanUid = uid.trim();
    final Box? box = boxByNfcUid(cleanUid);
    if (box != null) {
      return setItemBox(itemId, box.id);
    }
    final Anchor? anchor = anchorByNfcUid(cleanUid);
    if (anchor != null) {
      return setItemAnchor(itemId, anchor.id);
    }
    throw StateError('Метка $cleanUid не найдена');
  }

  Future<CatalogUndo?> removeItem(String id) async {
    final Item? item = itemById(id);
    if (item == null) {
      return null;
    }
    await _hydratePhotos(item);
    final CatalogData before = snapshot();
    _items.removeWhere((Item item) => item.id == id);
    notifyListeners();
    return _recordUndo(before);
  }

  /// Вещи в коробке. `null` — вещи без коробки.
  List<Item> itemsInBox(String? boxId) {
    return List<Item>.unmodifiable(
      _items.where((Item item) => item.boxId == boxId).toList()
        ..sort((Item a, Item b) => a.name.compareTo(b.name)),
    );
  }

  int itemCount(String boxId) => itemsInBox(boxId).length;

  /// Коробка и якорь взаимоисключающие; ссылки должны существовать.
  void _requireSingleBinding(String? boxId, String? anchorId) {
    if (boxId != null && anchorId != null) {
      throw StateError('Вещь привязывается либо к коробке, либо к якорю');
    }
    _requireBox(boxId);
    _requireAnchor(anchorId);
  }

  void _requireBox(String? boxId) {
    if (boxId == null) {
      return;
    }
    if (boxById(boxId) == null) {
      throw StateError('Коробка $boxId не найдена');
    }
  }

  void _requireAnchor(String? anchorId) {
    if (anchorId == null) {
      return;
    }
    if (anchorById(anchorId) == null) {
      throw StateError('Якорь $anchorId не найден');
    }
  }

  // --- Фотографии сущностей -------------------------------------------------

  /// Ищет сущность любого типа по идентификатору.
  Entity? entityById(String id) =>
      anchorById(id) ?? boxById(id) ?? itemById(id);

  /// Удаляет сущность любого типа.
  ///
  /// Удаление каскадное: коробки теряют якорь, вещи — коробку, сама сущность
  /// исчезает. Ошибки здесь не ожидаются, кроме неизвестного идентификатора.
  Future<CatalogUndo?> removeEntity(String id) async {
    final Entity? entity = entityById(id);
    if (entity == null) {
      throw StateError('Сущность $id не найдена');
    }
    if (entity is Anchor) {
      return removeAnchor(id);
    }
    if (entity is Box) {
      return removeBox(id);
    }
    if (entity is Item) {
      return removeItem(id);
    }
    throw StateError('Неизвестный вид сущности $id');
  }

  /// Обновляет сущность любого типа: наименование, описание, фотографии.
  void updateEntity(Entity entity) {
    if (entity is Anchor) {
      updateAnchor(entity);
      return;
    }
    if (entity is Box) {
      updateBox(entity);
      return;
    }
    if (entity is Item) {
      updateItem(entity);
      return;
    }
    throw StateError('Неизвестный тип сущности ${entity.runtimeType}');
  }

  /// Устанавливает NFC-код якорю или коробке.
  ///
  /// Код должен быть свободен среди якорей и коробок; `null` снимает метку.
  /// Возвращает отмену изменения или `null`, если код не изменился.
  CatalogUndo? setEntityNfcUid(String entityId, String? nfcUid) {
    final Entity? entity = entityById(entityId);
    if (entity is! NfcEntity) {
      throw StateError('Сущность $entityId не поддерживает NFC-метку');
    }
    final String? cleanUid = _cleanUid(nfcUid);
    if (entity.nfcUid == cleanUid) {
      return null;
    }
    _requireUniqueUid(cleanUid, exceptId: entityId);
    final CatalogData before = snapshot();
    updateEntity(entity.withNfcUid(cleanUid));
    return _recordUndo(before);
  }

  /// Владелец NFC-метки среди якорей и коробок; `null` — метка свободна.
  NfcEntity? nfcOwnerByUid(String uid) {
    final String? cleanUid = _cleanUid(uid);
    if (cleanUid == null) {
      return null;
    }
    return boxByNfcUid(cleanUid) ?? anchorByNfcUid(cleanUid);
  }

  /// Переносит метку [uid] с другой сущности того же вида на [entityId].
  ///
  /// Текущая метка цели, если она есть, снимается. Перенос между якорем и
  /// коробкой запрещён. Возвращает отмену изменения или `null`, если менять
  /// нечего.
  CatalogUndo? transferNfcUid(String entityId, String uid) {
    final Entity? entity = entityById(entityId);
    if (entity is! NfcEntity) {
      throw StateError('Сущность $entityId не поддерживает NFC-метку');
    }
    final String? cleanUid = _cleanUid(uid);
    if (cleanUid == null) {
      throw StateError('Пустой NFC-код');
    }
    final NfcEntity? owner = nfcOwnerByUid(cleanUid);
    if (owner == null) {
      return setEntityNfcUid(entityId, cleanUid);
    }
    if (owner.id == entityId) {
      return null;
    }
    if (owner.kind != entity.kind) {
      throw StateError(
        'Метку типа ${owner.kind.name} нельзя перенести на ${entity.kind.name}',
      );
    }
    final CatalogData before = snapshot();
    _replaceEntity(owner.withNfcUid(null));
    _replaceEntity(entity.withNfcUid(cleanUid));
    notifyListeners();
    return _recordUndo(before);
  }

  Entity _requireEntity(String id) {
    final Entity? found = entityById(id);
    if (found == null) {
      throw StateError('Сущность $id не найдена');
    }
    return found;
  }

  /// Заменяет сущность в её списке — фото меняются у всех типов одинаково.
  void _replaceEntity(Entity updated) {
    final int anchorIndex = _anchors.indexWhere(
      (Anchor a) => a.id == updated.id,
    );
    if (anchorIndex != -1) {
      _anchors[anchorIndex] = updated as Anchor;
      return;
    }
    final int boxIndex = _boxes.indexWhere((Box b) => b.id == updated.id);
    if (boxIndex != -1) {
      _boxes[boxIndex] = updated as Box;
      return;
    }
    final int itemIndex = _items.indexWhere((Item i) => i.id == updated.id);
    if (itemIndex != -1) {
      _items[itemIndex] = updated as Item;
      return;
    }
    throw StateError('Сущность ${updated.id} не найдена');
  }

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
    final CatalogPersistence? persistence = _persistence;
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
  Future<void> _hydratePhotos(Entity entity) async {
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
    _replaceEntity(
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
    return taken(_anchors) || taken(_boxes) || taken(_items);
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
    final Entity entity = _requireEntity(entityId);
    final String? cleanPath = _requirePhotoSource(path: path, bytes: bytes);
    final ItemPhoto photo = ItemPhoto(
      id: _newId('photo'),
      path: cleanPath,
      bytes: bytes,
      caption: caption.trim(),
      origin: origin,
      sourcePath: sourcePath,
      createdAt: createdAt,
      modifiedAt: modifiedAt,
    );
    final List<ItemPhoto> photos = <ItemPhoto>[...entity.photos, photo];
    _replaceEntity(entity.withPhotos(List<ItemPhoto>.unmodifiable(photos)));
    notifyListeners();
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
    final Entity entity = _requireEntity(entityId);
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
    _replaceEntity(entity.withPhotos(List<ItemPhoto>.unmodifiable(photos)));
    notifyListeners();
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
    final Entity entity = _requireEntity(entityId);
    final List<ItemPhoto> photos = entity.photos
        .map(
          (ItemPhoto p) =>
              p.id == photoId ? p.copyWith(caption: caption.trim()) : p,
        )
        .toList(growable: false);
    _replaceEntity(entity.withPhotos(List<ItemPhoto>.unmodifiable(photos)));
    notifyListeners();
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
          _requireEntity(entry.key),
          entry.value,
        ),
      );
    }

    final Set<String> paths = <String>{};
    for (final Entity entity in <Entity>[..._anchors, ..._boxes, ..._items]) {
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
      _replaceEntity(
        entry.key.withPhotos(List<ItemPhoto>.unmodifiable(photos)),
      );
    }
    notifyListeners();
  }

  /// Удаляет фотографию. Главной становится первая оставшаяся.
  Future<CatalogUndo?> removePhoto(String entityId, String photoId) async {
    final Entity entity = _requireEntity(entityId);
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
        _replaceEntity(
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
    final CatalogData before = snapshot();
    _photoBytesCache.remove(photoId);
    final List<ItemPhoto> photos = entity.photos
        .where((ItemPhoto p) => p.id != photoId)
        .toList(growable: false);
    _replaceEntity(entity.withPhotos(List<ItemPhoto>.unmodifiable(photos)));
    notifyListeners();
    return _recordUndo(before);
  }

  /// Делает фотографию главной: перемещает её в начало массива.
  void setDefaultPhoto(String entityId, String photoId) {
    final Entity entity = _requireEntity(entityId);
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
    _replaceEntity(entity.withPhotos(List<ItemPhoto>.unmodifiable(reordered)));
    notifyListeners();
  }

  // --- Поиск ---------------------------------------------------------------

  /// Ключ для поиска: нижний регистр, «ё» приравнена к «е».
  static String _searchKey(String value) =>
      value.toLowerCase().replaceAll('ё', 'е');

  /// Поиск по каталогу: нечёткий по слогам и по тегам.
  ///
  /// Запрос делится на слоги по пробелам. Вещи, где нашлись все слоги, идут
  /// первыми; дальше — группы по одному слогу в алфавитном порядке слогов.
  /// Слоги ищутся в названии и описании вещи, названии её коробки и якоря
  /// (для вещи в коробке — якоря коробки) и названиях её тегов. Внутри группы —
  /// по алфавиту названий. Если переданы теги, вещь должна содержать хотя бы
  /// один из них; по числу совпадений теги не ранжируются.
  List<Item> searchItemsRanked(
    String query, {
    List<String> tagIds = const <String>[],
  }) {
    final Set<String> tokens = _searchKey(query)
        .split(RegExp(r'\s+'))
        .where((String token) => token.isNotEmpty)
        .toSet();
    final Set<String> wantedTags = tagIds.toSet();

    bool matchesTags(Item item) =>
        wantedTags.isEmpty || item.tagIds.any(wantedTags.contains);

    final List<Item> candidates = _items
        .where(matchesTags)
        .toList(growable: false);

    int byName(Item a, Item b) =>
        _searchKey(a.name).compareTo(_searchKey(b.name));

    if (tokens.isEmpty) {
      final List<Item> all = List<Item>.of(candidates)..sort(byName);
      return List<Item>.unmodifiable(all);
    }

    final Map<String, List<Item>> groups = <String, List<Item>>{};
    for (final Item item in candidates) {
      final String searchText = _searchTextOf(item);
      final List<String> matched =
          tokens.where((String token) => searchText.contains(token)).toList()
            ..sort();
      if (matched.isEmpty) {
        continue;
      }
      final String key = matched.join(' ');
      groups.putIfAbsent(key, () => <Item>[]).add(item);
    }

    final List<String> keys = groups.keys.toList()
      ..sort((String a, String b) {
        final int byCount = b.split(' ').length.compareTo(a.split(' ').length);
        return byCount != 0 ? byCount : a.compareTo(b);
      });

    final List<Item> result = <Item>[];
    for (final String key in keys) {
      final List<Item> group = List<Item>.of(groups[key]!)..sort(byName);
      result.addAll(group);
    }
    return List<Item>.unmodifiable(result);
  }

  /// Текст вещи для поиска по всем полям (FR-177).
  String _searchTextOf(Item item) {
    final List<String> parts = <String>[item.name, item.description];
    final Box? box = item.boxId == null ? null : boxById(item.boxId!);
    if (box != null) {
      parts.add(box.name);
    }
    final String? anchorId = box != null ? box.anchorId : item.anchorId;
    final Anchor? anchor = anchorId == null ? null : anchorById(anchorId);
    if (anchor != null) {
      parts.add(anchor.name);
    }
    for (final String tagId in item.tagIds) {
      final Tag? tag = catalogTagById(tagId);
      if (tag != null) {
        parts.add(tag.name);
      }
    }
    return _searchKey(parts.join(' '));
  }

  /// Простой поиск по названию — обёртка над ранжированным.
  List<Item> searchItems(String query) => searchItemsRanked(query);

  // --- Виды тегов и теги ---------------------------------------------------

  /// Виды тегов по алфавиту названий.
  List<TagType> get tagTypes {
    final List<TagType> sorted = List<TagType>.of(_tagTypes)
      ..sort(
        (TagType a, TagType b) =>
            _searchKey(a.name).compareTo(_searchKey(b.name)),
      );
    return List<TagType>.unmodifiable(sorted);
  }

  TagType addTagType(String name, {int color = kDefaultTagTypeColor}) {
    final String normalized = _requireText(name, 'название вида тегов');
    if (_tagTypes.any((TagType type) => type.name == normalized)) {
      throw StateError('Вид тегов «$normalized» уже существует');
    }
    final DateTime now = DateTime.now();
    final TagType type = TagType(
      id: _newId('tagtype'),
      name: normalized,
      color: color,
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
    if (_tagTypes.any((TagType t) => t.id != type.id && t.name == normalized)) {
      throw StateError('Вид тегов «$normalized» уже существует');
    }
    _tagTypes[index] = type.copyWith(name: normalized);
    notifyListeners();
  }

  /// Удаляет вид тегов вместе с его значениями; значения снимаются с вещей.
  CatalogUndo? removeTagType(String id) {
    final CatalogData before = snapshot();
    final Set<String> removedTagIds = _tags
        .where((Tag tag) => tag.tagTypeId == id)
        .map((Tag tag) => tag.id)
        .toSet();
    _tagTypes.removeWhere((TagType type) => type.id == id);
    _tags.removeWhere((Tag tag) => tag.tagTypeId == id);
    _stripTagsFromItems(removedTagIds);
    notifyListeners();
    return _recordUndo(before);
  }

  TagType? tagTypeById(String id) {
    for (final TagType type in _tagTypes) {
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
      _tags.where((Tag tag) => tag.tagTypeId == tagTypeId).toList()..sort(
        (Tag a, Tag b) => _searchKey(a.name).compareTo(_searchKey(b.name)),
      ),
    );
  }

  Tag addTag({required String tagTypeId, required String name}) {
    _requireTagType(tagTypeId);
    final String normalized = _requireText(name, 'название тега');
    if (_tags.any(
      (Tag tag) => tag.tagTypeId == tagTypeId && tag.name == normalized,
    )) {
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
    if (_tags.any(
      (Tag t) =>
          t.id != tag.id &&
          t.tagTypeId == tag.tagTypeId &&
          t.name == normalized,
    )) {
      throw StateError('Тег «$normalized» уже есть в этом виде');
    }
    _tags[index] = tag.copyWith(name: normalized);
    notifyListeners();
  }

  /// Удаляет тег и снимает его со всех вещей.
  CatalogUndo? removeTag(String id) {
    final CatalogData before = snapshot();
    _tags.removeWhere((Tag tag) => tag.id == id);
    _stripTagsFromItems(<String>{id});
    notifyListeners();
    return _recordUndo(before);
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

  // --- Целостность ---------------------------------------------------------

  /// Проверяет и починяет ссылочную целостность данных.
  ///
  /// Нужна, когда данные приходят извне: из будущего хранилища или правок руками.
  /// Возвращает список исправлений; пустой список — данные корректны.
  ///
  /// Коробка без якоря — допустимое состояние: битый `anchorId` обнуляется,
  /// сама коробка остаётся.
  List<String> repairIntegrity() {
    final List<String> issues = <String>[];

    // 1. Заданный NFC-код уникален — и у якорей, и у коробок.
    final Set<String> seenUids = <String>{};
    for (int i = 0; i < _anchors.length; i++) {
      final Anchor anchor = _anchors[i];
      final String? uid = anchor.nfcUid;
      if (uid == null) {
        continue;
      }
      if (uid.trim().isEmpty || !seenUids.add(uid)) {
        issues.add('У якоря ${anchor.id} снят пустой или повторный NFC-код');
        _anchors[i] = anchor.copyWith(clearNfcUid: true);
      }
    }
    for (int i = 0; i < _boxes.length; i++) {
      final Box box = _boxes[i];
      final String? uid = box.nfcUid;
      if (uid == null) {
        continue;
      }
      if (uid.trim().isEmpty || !seenUids.add(uid)) {
        issues.add('У коробки ${box.id} снят пустой или повторный NFC-код');
        _boxes[i] = box.copyWith(clearNfcUid: true);
      }
    }
    final Map<String, Anchor> anchorsById = <String, Anchor>{
      for (final Anchor anchor in _anchors) anchor.id: anchor,
    };
    final Set<String> boxIds = _boxes.map((Box box) => box.id).toSet();

    // 2. Битый якорь коробки обнуляется: коробка остаётся без якоря.
    for (int i = 0; i < _boxes.length; i++) {
      final Box box = _boxes[i];
      final String? anchorId = box.anchorId;
      if (anchorId != null && !anchorsById.containsKey(anchorId)) {
        issues.add(
          'У коробки ${box.nfcUid ?? box.id} снят несуществующий якорь',
        );
        _boxes[i] = box.copyWith(clearAnchor: true);
      }
    }

    // 3. Соседство: битые ссылки убираем, симметрию восстанавливаем.
    final Map<String, Set<String>> links = <String, Set<String>>{};
    for (int i = 0; i < _anchors.length; i++) {
      final Anchor anchor = _anchors[i];
      final Set<String> cleaned = <String>{};
      for (final String neighborId in anchor.neighborIds) {
        if (neighborId == anchor.id || !anchorsById.containsKey(neighborId)) {
          issues.add(
            'У якоря ${anchor.nfcUid ?? anchor.id} убрана битая соседняя ссылка',
          );
          continue;
        }
        cleaned.add(neighborId);
      }
      links[anchor.id] = cleaned;
      if (!setEquals(cleaned, anchor.neighborIds.toSet())) {
        _anchors[i] = anchor.copyWith(
          neighborIds: List<String>.unmodifiable(cleaned),
        );
      }
    }
    final Map<String, Set<String>> symmetric = <String, Set<String>>{
      for (final MapEntry<String, Set<String>> entry in links.entries)
        entry.key: <String>{...entry.value},
    };
    for (final MapEntry<String, Set<String>> entry in links.entries) {
      for (final String neighborId in entry.value) {
        symmetric[neighborId]?.add(entry.key);
      }
    }
    for (int i = 0; i < _anchors.length; i++) {
      final Anchor anchor = _anchors[i];
      final Set<String> next = symmetric[anchor.id] ?? <String>{};
      if (!setEquals(next, anchor.neighborIds.toSet())) {
        issues.add(
          'Восстановлена симметрия соседства у ${anchor.nfcUid ?? anchor.id}',
        );
        _anchors[i] = anchor.copyWith(
          neighborIds: List<String>.unmodifiable(next),
        );
      }
    }

    // 4. Вещи: коробка и якорь существуют и не заданы одновременно.
    final Set<String> usedPaths = <String>{};
    final Set<String> usedPhotoIds = <String>{};
    for (int i = 0; i < _items.length; i++) {
      final Item item = _items[i];
      String? boxId = item.boxId;
      String? anchorId = item.anchorId;

      if (boxId != null && !boxIds.contains(boxId)) {
        issues.add('У вещи «${item.name}» снята несуществующая коробка');
        boxId = null;
      }
      if (anchorId != null && !anchorsById.containsKey(anchorId)) {
        issues.add('У вещи «${item.name}» снят несуществующий якорь');
        anchorId = null;
      }
      if (boxId != null && anchorId != null) {
        issues.add('У вещи «${item.name}» снят якорь: вещь лежит в коробке');
        anchorId = null;
      }

      final Set<String> usedTypes = <String>{};
      final List<String> cleanedTags = <String>[];
      for (final String tagId in item.tagIds) {
        final Tag? tag = catalogTagById(tagId);
        if (tag == null ||
            tagTypeById(tag.tagTypeId) == null ||
            !usedTypes.add(tag.tagTypeId)) {
          issues.add('У вещи «${item.name}» убран некорректный тег');
          continue;
        }
        cleanedTags.add(tagId);
      }

      final List<ItemPhoto> cleanedPhotos = <ItemPhoto>[];
      for (final ItemPhoto photo in item.photos) {
        final String? path = photo.path;
        final bool hasPath = path != null && path.trim().isNotEmpty;
        final bool hasStoredBytes =
            (photo.bytes != null && photo.bytes!.isNotEmpty) ||
            photo.inDatabase;
        if (!hasPath && !hasStoredBytes) {
          issues.add('У вещи «${item.name}» убрано битое фото');
          continue;
        }
        if (hasPath && !usedPaths.add(path)) {
          issues.add('У вещи «${item.name}» убрано фото с повторным путём');
          continue;
        }
        if (!usedPhotoIds.add(photo.id)) {
          issues.add('У вещи «${item.name}» убрано фото с повторным id');
          continue;
        }
        cleanedPhotos.add(photo);
      }

      if (boxId != item.boxId ||
          anchorId != item.anchorId ||
          !listEquals(cleanedTags, item.tagIds) ||
          !listEquals(cleanedPhotos, item.photos)) {
        _items[i] = item.copyWith(
          boxId: boxId,
          clearBox: boxId == null,
          anchorId: anchorId,
          clearAnchor: anchorId == null,
          tagIds: List<String>.unmodifiable(cleanedTags),
          photos: List<ItemPhoto>.unmodifiable(cleanedPhotos),
        );
      }
    }

    // 5. Теги: вид существует.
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

  String? _cleanUid(String? uid) {
    final String? trimmed = uid?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  String _newId(String prefix) {
    _idCounter += 1;
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}-$_idCounter';
  }
}

/// Отношение якоря к цели поиска.
enum GeoTagRelation {
  /// Якорь самой вещи — «горячо».
  target,

  /// Соседний якорь — «тепло».
  neighbor,

  /// Всё остальное — «холодно».
  other,
}
