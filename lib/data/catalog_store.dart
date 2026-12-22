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
import 'catalog/catalog_queries.dart';
import 'catalog/catalog_repair.dart';
import 'db/catalog_persistence.dart';

export 'catalog/catalog_queries.dart' show GeoTagRelation;

part 'catalog/photo_service.dart';
part 'catalog/tag_service.dart';
part 'catalog/nfc_service.dart';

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
    _photoService = CatalogPhotoService(this);
    _tagService = CatalogTagService(this);
    _nfcService = CatalogNfcService(this);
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
  late final CatalogPhotoService _photoService;
  late final CatalogTagService _tagService;
  late final CatalogNfcService _nfcService;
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
      _photoService.clearCache();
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
      _photoService.clearCache();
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
    _nfcService.requireUniqueUid(cleanUid);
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
    _nfcService.requireUniqueUid(cleanUid, exceptId: anchor.id);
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
    await _photoService.hydratePhotos(anchor);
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
  List<Anchor> neighborsOf(String anchorId) =>
      CatalogQueries(snapshot()).neighborsOf(anchorId);

  /// Отношение якоря к цели поиска: цель, сосед или чужой.
  GeoTagRelation relationTo(String anchorId, String targetAnchorId) =>
      CatalogQueries(snapshot()).relationTo(anchorId, targetAnchorId);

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
    _nfcService.requireUniqueUid(cleanUid);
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
    _nfcService.requireUniqueUid(cleanUid, exceptId: box.id);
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
    await _photoService.hydratePhotos(box);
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
    _tagService.requireTags(tagIds);
    final DateTime now = DateTime.now();
    final Item item = Item(
      id: _newId('item'),
      name: _requireText(name, 'название вещи'),
      description: description.trim(),
      boxId: boxId,
      anchorId: anchorId,
      photos: List<ItemPhoto>.unmodifiable(photos),
      tagIds: _tagService.normalizeTagIds(tagIds),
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
    _tagService.requireTags(item.tagIds);
    _items[index] = item.copyWith(
      photos: List<ItemPhoto>.unmodifiable(item.photos),
      tagIds: _tagService.normalizeTagIds(item.tagIds),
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
    await _photoService.hydratePhotos(item);
    final CatalogData before = snapshot();
    _items.removeWhere((Item item) => item.id == id);
    notifyListeners();
    return _recordUndo(before);
  }

  /// Вещи в коробке. `null` — вещи без коробки.
  List<Item> itemsInBox(String? boxId) =>
      CatalogQueries(snapshot()).itemsInBox(boxId);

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
  CatalogUndo? setEntityNfcUid(String entityId, String? nfcUid) =>
      _nfcService.setEntityNfcUid(entityId, nfcUid);

  /// Владелец NFC-метки среди якорей и коробок; `null` — метка свободна.
  NfcEntity? nfcOwnerByUid(String uid) => _nfcService.nfcOwnerByUid(uid);

  /// Переносит метку [uid] с другой сущности того же вида на [entityId].
  ///
  /// Текущая метка цели, если она есть, снимается. Перенос между якорем и
  /// коробкой запрещён. Возвращает отмену изменения или `null`, если менять
  /// нечего.
  CatalogUndo? transferNfcUid(String entityId, String uid) =>
      _nfcService.transferNfcUid(entityId, uid);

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
  Future<Uint8List?> photoBytes(ItemPhoto photo) =>
      _photoService.photoBytes(photo);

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
  }) => _photoService.addPhoto(
    entityId,
    path: path,
    bytes: bytes,
    caption: caption,
    origin: origin,
    sourcePath: sourcePath,
    createdAt: createdAt,
    modifiedAt: modifiedAt,
  );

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
  }) => _photoService.replacePhoto(
    entityId,
    photoId,
    path: path,
    bytes: bytes,
    origin: origin,
    sourcePath: sourcePath,
    createdAt: createdAt,
    modifiedAt: modifiedAt,
  );

  /// Меняет текстовое описание фотографии.
  void updatePhotoCaption(String entityId, String photoId, String caption) =>
      _photoService.updatePhotoCaption(entityId, photoId, caption);

  /// Заменяет фотографии сразу у нескольких сущностей и сохраняет каталог
  /// одним снимком. Нужно массовой конвертации (FR-40).
  void replaceEntityPhotos(Map<String, List<ItemPhoto>> photosByEntity) =>
      _photoService.replaceEntityPhotos(photosByEntity);

  /// Удаляет фотографию. Главной становится первая оставшаяся.
  Future<CatalogUndo?> removePhoto(String entityId, String photoId) =>
      _photoService.removePhoto(entityId, photoId);

  /// Делает фотографию главной: перемещает её в начало массива.
  void setDefaultPhoto(String entityId, String photoId) =>
      _photoService.setDefaultPhoto(entityId, photoId);
  // --- Поиск ---------------------------------------------------------------

  /// Поиск по каталогу: нечёткий по слогам и по тегам.
  List<Item> searchItemsRanked(
    String query, {
    List<String> tagIds = const <String>[],
  }) => CatalogQueries(snapshot()).searchItemsRanked(query, tagIds: tagIds);

  /// Простой поиск по названию — обёртка над ранжированным.
  List<Item> searchItems(String query) => searchItemsRanked(query);

  // --- Виды тегов и теги ---------------------------------------------------

  /// Виды тегов по алфавиту названий.
  List<TagType> get tagTypes => _tagService.tagTypes;

  TagType addTagType(String name, {int color = kDefaultTagTypeColor}) =>
      _tagService.addTagType(name, color: color);

  void updateTagType(TagType type) => _tagService.updateTagType(type);

  /// Удаляет вид тегов вместе с его значениями; значения снимаются с вещей.
  CatalogUndo? removeTagType(String id) => _tagService.removeTagType(id);

  TagType? tagTypeById(String id) => _tagService.tagTypeById(id);

  /// Цвет тега по цвету его вида; неизвестный вид даёт цвет по умолчанию.
  int colorOfTag(Tag tag) => _tagService.colorOfTag(tag);

  /// Теги одного вида, по алфавиту.
  List<Tag> tagsOfType(String tagTypeId) => _tagService.tagsOfType(tagTypeId);

  Tag addTag({required String tagTypeId, required String name}) =>
      _tagService.addTag(tagTypeId: tagTypeId, name: name);

  void updateTag(Tag tag) => _tagService.updateTag(tag);

  /// Удаляет тег и снимает его со всех вещей.
  CatalogUndo? removeTag(String id) => _tagService.removeTag(id);

  Tag? catalogTagById(String id) => _tagService.catalogTagById(id);

  /// Все теги каталога по алфавиту.
  List<Tag> get tags => _tagService.tags;

  /// Полностью заменяет набор тегов у вещи.
  void setItemTags(String itemId, List<String> tagIds) =>
      _tagService.setItemTags(itemId, tagIds);

  /// Теги вещи.
  List<Tag> tagsOfItem(String itemId) =>
      CatalogQueries(snapshot()).tagsOfItem(itemId);

  List<Item> itemsWithTag(String tagId) =>
      CatalogQueries(snapshot()).itemsWithTag(tagId);

  List<Item> itemsWithAnyTag(Iterable<String> tagIds) =>
      CatalogQueries(snapshot()).itemsWithAnyTag(tagIds);

  // --- Целостность ---------------------------------------------------------

  /// Проверяет и починяет ссылочную целостность данных.
  ///
  /// Нужна, когда данные приходят извне: из будущего хранилища или правок руками.
  /// Возвращает список исправлений; пустой список — данные корректны.
  ///
  /// Коробка без якоря — допустимое состояние: битый `anchorId` обнуляется,
  /// сама коробка остаётся.
  List<String> repairIntegrity() {
    final List<String> issues = repairCatalogIntegrity(
      anchors: _anchors,
      boxes: _boxes,
      items: _items,
      tagTypes: _tagTypes,
      tags: _tags,
    );
    if (issues.isNotEmpty) {
      notifyListeners();
    }
    return issues;
  }

  // --- Внутреннее ----------------------------------------------------------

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
