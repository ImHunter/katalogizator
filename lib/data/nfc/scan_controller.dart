import 'dart:async';

import 'package:flutter/foundation.dart';

import '../catalog_store.dart';
import '../catalog_undo.dart';
import '../models/anchor.dart';
import '../models/box.dart';
import '../models/entity.dart';
import '../models/item.dart';
import '../models/nfc_entity.dart';
import 'nfc_scanner.dart';
import 'nfc_tag_assignment.dart';
import 'scan_mode.dart';
import 'scan_outcome.dart';

/// Обработка всех NFC-сканов приложения.
///
/// Держит текущий режим (FR-150), гасит повтор одной и той же метки за
/// 2 секунды (FR-151) и отдаёт результат скана экрану через [outcomes].
class ScanController extends ChangeNotifier {
  ScanController({
    required this.scanner,
    required this.store,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _subscription = scanner.uids.listen(_onUid);
  }

  /// Окно подавления повтора той же метки (FR-151).
  static const Duration repeatWindow = Duration(seconds: 2);

  final NfcScanner scanner;
  final CatalogStore store;
  final DateTime Function() _now;
  late final StreamSubscription<String> _subscription;
  final StreamController<ScanOutcome> _outcomes =
      StreamController<ScanOutcome>.broadcast();
  final Map<String, DateTime> _lastAccepted = <String, DateTime>{};

  ScanMode _mode = const NormalScanMode();
  int _pauseDepth = 0;
  NfcAvailability? _availability;
  bool _disposed = false;

  /// Текущий режим обработки сканов.
  ScanMode get mode => _mode;

  /// Сканы временно игнорируются (открыт диалог, меню или новая карточка).
  bool get isPaused => _pauseDepth > 0;

  /// Результаты обработанных сканов для экрана.
  Stream<ScanOutcome> get outcomes => _outcomes.stream;

  /// Доступность NFC на устройстве (FR-54, FR-55).
  Future<NfcAvailability> checkAvailability() => scanner.checkAvailability();

  /// Последнее известное состояние NFC; `null` — ещё не проверяли.
  NfcAvailability? get availability => _availability;

  /// Можно ли сейчас пользоваться сканированием.
  bool get canScan =>
      _availability != NfcAvailability.disabled &&
      _availability != NfcAvailability.notSupported;

  /// Перепроверяет доступность NFC (при запуске и при возврате в приложение).
  Future<void> refreshAvailability() async {
    final NfcAvailability next;
    try {
      next = await scanner.checkAvailability();
    } on Object {
      return;
    }
    if (next == _availability) {
      return;
    }
    _availability = next;
    notifyListeners();
  }

  /// Временно игнорировать сканы, пока открыт диалог или меню.
  ///
  /// Вызовы считаются: диалог сам приостанавливает сканы, а экран может
  /// приостановить их дополнительно на время своего сценария.
  void pause() {
    if (_disposed) {
      return;
    }
    _pauseDepth++;
    if (_pauseDepth == 1) {
      notifyListeners();
    }
  }

  /// Возобновить обработку сканов после [pause].
  void resume() {
    if (_disposed) {
      return;
    }
    if (_pauseDepth == 0) {
      return;
    }
    _pauseDepth--;
    if (_pauseDepth == 0) {
      notifyListeners();
    }
  }

  /// Доступен ли поиск для вещи: у неё есть якорь напрямую или через коробку
  /// (FR-67).
  bool canSearch(String itemId) {
    final Item? item = store.itemById(itemId);
    if (item == null) {
      return false;
    }
    final String? anchorId = item.boxId != null
        ? store.boxById(item.boxId!)?.anchorId
        : item.anchorId;
    return anchorId != null && store.anchorById(anchorId) != null;
  }

  /// Включает режим поиска «Бинго» из карточки вещи (FR-21).
  ///
  /// Без якоря режим недоступен (FR-67) — возвращает `false`.
  bool startSearch(String itemId) {
    if (!canScan || !canSearch(itemId)) {
      return false;
    }
    _setMode(SearchScanMode(itemId));
    return true;
  }

  /// Включает режим определения соседей на экране «Соседи» (FR-136).
  bool startNeighbors(String anchorId) {
    if (!canScan || store.anchorById(anchorId) == null) {
      return false;
    }
    _setMode(NeighborsScanMode(anchorId));
    return true;
  }

  /// Включает быстрый выбор одного поля карточки (FR-143).
  bool startQuickScan(QuickScanMode mode) {
    if (!canScan) {
      return false;
    }
    final bool exists = switch (mode.target) {
      QuickScanTarget.itemBox ||
      QuickScanTarget.itemAnchor => store.itemById(mode.targetId) != null,
      QuickScanTarget.boxAnchor => store.boxById(mode.targetId) != null,
    };
    if (!exists) {
      return false;
    }
    _setMode(mode);
    return true;
  }

  /// Включает установку NFC-метки на якорь или коробку из карточки.
  ///
  /// Без доступного NFC или для сущности без поддержки метки возвращает
  /// `false`.
  bool startSetTag(String entityId) {
    final Entity? entity = store.entityById(entityId);
    if (!canScan || entity is! NfcEntity) {
      return false;
    }
    // Новый режим установки начинает отсчёт повтора заново: та же метка,
    // приложенная сразу после предыдущего скана, должна обработаться.
    _lastAccepted.clear();
    _setMode(SetTagScanMode(entityId));
    return true;
  }

  /// Возвращает обычный режим сканирования.
  void stopMode() => _setMode(const NormalScanMode());

  void _setMode(ScanMode mode) {
    if (_disposed) {
      return;
    }
    _mode = mode;
    _pauseDepth = 0;
    notifyListeners();
  }

  void _onUid(String uid) {
    if (_pauseDepth > 0) {
      return;
    }
    final DateTime now = _now();
    final DateTime? last = _lastAccepted[uid];
    if (last != null && now.difference(last) < repeatWindow) {
      final Entity? scanned =
          store.boxByNfcUid(uid) ?? store.anchorByNfcUid(uid);
      _outcomes.add(RepeatScanOutcome(uid: uid, time: now, scanned: scanned));
      return;
    }
    _lastAccepted[uid] = now;
    _pruneAccepted(now);
    final ScanOutcome? outcome = _handle(uid);
    if (outcome != null) {
      _outcomes.add(outcome);
    }
  }

  void _pruneAccepted(DateTime now) {
    if (_lastAccepted.length < 32) {
      return;
    }
    _lastAccepted.removeWhere(
      (String _, DateTime time) => now.difference(time) >= repeatWindow,
    );
  }

  ScanOutcome? _handle(String uid) {
    final ScanMode mode = _mode;
    if (mode is SearchScanMode) {
      return _handleSearch(mode.itemId, uid);
    }
    if (mode is NeighborsScanMode) {
      return _handleNeighbors(mode.anchorId, uid);
    }
    if (mode is QuickScanMode) {
      return _handleQuickScan(mode, uid);
    }
    if (mode is SetTagScanMode) {
      return _handleSetTag(mode, uid);
    }
    return _handleNormal(uid);
  }

  ScanOutcome _handleNormal(String uid) {
    final Box? box = store.boxByNfcUid(uid);
    if (box != null) {
      return OpenEntityOutcome(box);
    }
    final Anchor? anchor = store.anchorByNfcUid(uid);
    if (anchor != null) {
      return OpenEntityOutcome(anchor);
    }
    return NewTagOutcome(uid);
  }

  ScanOutcome? _handleSearch(String itemId, String uid) {
    final Item? item = store.itemById(itemId);
    if (item == null) {
      _setMode(const NormalScanMode());
      return null;
    }
    final String? targetBoxId = item.boxId;
    final String? targetAnchorId = targetBoxId != null
        ? store.boxById(targetBoxId)?.anchorId
        : item.anchorId;
    final Anchor? targetAnchor = targetAnchorId == null
        ? null
        : store.anchorById(targetAnchorId);
    if (targetAnchor == null) {
      _setMode(const NormalScanMode());
      return null;
    }

    final Box? box = store.boxByNfcUid(uid);
    Entity? scanned;
    SearchHeat heat;
    if (box != null) {
      scanned = box;
      if (box.id == targetBoxId) {
        heat = SearchHeat.bingo;
      } else if (box.anchorId == null) {
        heat = SearchHeat.miss;
      } else {
        heat = _heatFor(targetAnchor, box.anchorId!);
      }
    } else {
      final Anchor? anchor = store.anchorByNfcUid(uid);
      if (anchor == null) {
        heat = SearchHeat.miss;
      } else {
        scanned = anchor;
        if (anchor.id == targetAnchor.id) {
          heat = targetBoxId == null ? SearchHeat.bingo : SearchHeat.hot;
        } else {
          heat = _heatFor(targetAnchor, anchor.id);
        }
      }
    }

    final SearchScanOutcome outcome = SearchScanOutcome(
      uid: uid,
      heat: heat,
      time: _now(),
      scanned: scanned,
    );
    if (heat == SearchHeat.bingo) {
      _setMode(const NormalScanMode());
    }
    return outcome;
  }

  /// Оценка якоря относительно якоря цели.
  SearchHeat _heatFor(Anchor target, String anchorId) {
    if (anchorId == target.id) {
      return SearchHeat.hot;
    }
    if (target.neighborIds.contains(anchorId)) {
      return SearchHeat.warm;
    }
    return SearchHeat.cold;
  }

  ScanOutcome? _handleNeighbors(String anchorId, String uid) {
    final Anchor? current = store.anchorById(anchorId);
    if (current == null) {
      _setMode(const NormalScanMode());
      return null;
    }
    final Box? box = store.boxByNfcUid(uid);
    if (box != null) {
      final String? anchorOfBox = box.anchorId;
      final Anchor? target = anchorOfBox == null
          ? null
          : store.anchorById(anchorOfBox);
      if (target == null) {
        return NeighborsScanOutcome(
          kind: NeighborEventKind.boxWithoutAnchor,
          uid: uid,
          box: box,
        );
      }
      return _neighborForAnchor(current, target, uid, box);
    }
    final Anchor? anchor = store.anchorByNfcUid(uid);
    if (anchor == null) {
      return NeighborsScanOutcome(kind: NeighborEventKind.unknownTag, uid: uid);
    }
    return _neighborForAnchor(current, anchor, uid, null);
  }

  NeighborsScanOutcome _neighborForAnchor(
    Anchor current,
    Anchor target,
    String uid,
    Box? box,
  ) {
    if (target.id == current.id) {
      return NeighborsScanOutcome(
        kind: NeighborEventKind.selfRead,
        uid: uid,
        anchor: target,
        box: box,
      );
    }
    if (current.neighborIds.contains(target.id)) {
      return NeighborsScanOutcome(
        kind: NeighborEventKind.confirmed,
        uid: uid,
        anchor: target,
        box: box,
      );
    }
    store.setNeighbors(current.id, <String>[...current.neighborIds, target.id]);
    return NeighborsScanOutcome(
      kind: NeighborEventKind.added,
      uid: uid,
      anchor: target,
      box: box,
    );
  }

  ScanOutcome? _handleQuickScan(QuickScanMode mode, String uid) {
    final Item? item = switch (mode.target) {
      QuickScanTarget.itemBox ||
      QuickScanTarget.itemAnchor => store.itemById(mode.targetId),
      QuickScanTarget.boxAnchor => null,
    };
    if ((mode.target == QuickScanTarget.itemBox ||
            mode.target == QuickScanTarget.itemAnchor) &&
        item == null) {
      _setMode(const NormalScanMode());
      return null;
    }
    if (mode.target == QuickScanTarget.boxAnchor &&
        store.boxById(mode.targetId) == null) {
      _setMode(const NormalScanMode());
      return null;
    }

    if (mode.target == QuickScanTarget.itemBox) {
      final Box? box = store.boxByNfcUid(uid);
      if (box == null) {
        return QuickScanMissOutcome(mode);
      }
      final CatalogUndo? undo = store.setItemBox(item!.id, box.id);
      _setMode(const NormalScanMode());
      return QuickScanSuccessOutcome(mode, undo: undo);
    }

    final Anchor? anchor = store.anchorByNfcUid(uid);
    if (anchor == null) {
      return QuickScanMissOutcome(mode);
    }
    final CatalogUndo? undo = mode.target == QuickScanTarget.itemAnchor
        ? store.setItemAnchor(item!.id, anchor.id)
        : store.setBoxAnchor(mode.targetId, anchor.id);
    _setMode(const NormalScanMode());
    return QuickScanSuccessOutcome(mode, undo: undo);
  }

  ScanOutcome? _handleSetTag(SetTagScanMode mode, String uid) {
    final Entity? target = store.entityById(mode.entityId);
    if (target is! NfcEntity) {
      _setMode(const NormalScanMode());
      return null;
    }
    final NfcTagAssignmentService assignments = NfcTagAssignmentService(store);
    final NfcTagDecision decision = assignments.decide(target, uid);
    switch (decision) {
      case NfcTagFree():
        final CatalogUndo? undo = assignments.assignFree(target, uid);
        _setMode(const NormalScanMode());
        return SetTagSuccessOutcome(mode, uid: uid, undo: undo);
      case NfcTagOwn():
        _setMode(const NormalScanMode());
        return SetTagSuccessOutcome(mode, uid: uid);
      case NfcTagTransferRequired(:final NfcEntity owner):
        return SetTagConflictOutcome(mode, owner: owner, uid: uid);
      case NfcTagWrongKind(:final NfcEntity owner):
        return SetTagConflictOutcome(mode, owner: owner, uid: uid);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    _outcomes.close();
    super.dispose();
  }
}
