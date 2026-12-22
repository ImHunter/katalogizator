part of '../catalog_store.dart';

/// NFC-метки якорей и коробок: уникальность, установка и перенос.
class CatalogNfcService {
  CatalogNfcService(this._store);

  final CatalogStore _store;

  /// Общий NFC-код уникален среди якорей и коробок; отсутствие кода — не код.
  void requireUniqueUid(String? uid, {String? exceptId}) {
    if (uid == null) {
      return;
    }
    final bool taken =
        _store._anchors.any(
          (Anchor anchor) => anchor.id != exceptId && anchor.nfcUid == uid,
        ) ||
        _store._boxes.any((Box box) => box.id != exceptId && box.nfcUid == uid);
    if (taken) {
      throw StateError('Метка $uid уже есть в реестре');
    }
  }

  /// Устанавливает NFC-код якорю или коробке.
  ///
  /// Код должен быть свободен среди якорей и коробок; `null` снимает метку.
  /// Возвращает отмену изменения или `null`, если код не изменился.
  CatalogUndo? setEntityNfcUid(String entityId, String? nfcUid) {
    final Entity? entity = _store.entityById(entityId);
    if (entity is! NfcEntity) {
      throw StateError('Сущность $entityId не поддерживает NFC-метку');
    }
    final String? cleanUid = _store._cleanUid(nfcUid);
    if (entity.nfcUid == cleanUid) {
      return null;
    }
    requireUniqueUid(cleanUid, exceptId: entityId);
    final CatalogData before = _store.snapshot();
    _store.updateEntity(entity.withNfcUid(cleanUid));
    return _store._recordUndo(before);
  }

  /// Владелец NFC-метки среди якорей и коробок; `null` — метка свободна.
  NfcEntity? nfcOwnerByUid(String uid) {
    final String? cleanUid = _store._cleanUid(uid);
    if (cleanUid == null) {
      return null;
    }
    return _store.boxByNfcUid(cleanUid) ?? _store.anchorByNfcUid(cleanUid);
  }

  /// Переносит метку [uid] с другой сущности того же вида на [entityId].
  ///
  /// Текущая метка цели, если она есть, снимается. Перенос между якорем и
  /// коробкой запрещён. Возвращает отмену изменения или `null`, если менять
  /// нечего.
  CatalogUndo? transferNfcUid(String entityId, String uid) {
    final Entity? entity = _store.entityById(entityId);
    if (entity is! NfcEntity) {
      throw StateError('Сущность $entityId не поддерживает NFC-метку');
    }
    final String? cleanUid = _store._cleanUid(uid);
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
    if (!_sameKind(owner, entity)) {
      throw StateError(
        'Метку типа ${_kindName(owner)} нельзя перенести на ${_kindName(entity)}',
      );
    }
    final CatalogData before = _store.snapshot();
    _store._replaceEntity(owner.withNfcUid(null));
    _store._replaceEntity(entity.withNfcUid(cleanUid));
    _store.notifyListeners();
    return _store._recordUndo(before);
  }

  static bool _sameKind(NfcEntity first, NfcEntity second) =>
      (first is Anchor && second is Anchor) || (first is Box && second is Box);

  static String _kindName(NfcEntity entity) =>
      entity is Anchor ? 'anchor' : 'box';
}
