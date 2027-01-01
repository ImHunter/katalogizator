import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/catalog_store.dart';
import '../../data/models/entity.dart';
import '../../data/models/item.dart';
import '../../data/models/nfc_entity.dart';
import '../../data/nfc/nfc_scanner.dart';
import 'handlers/neighbors_scan_mode_handler.dart';
import 'handlers/normal_scan_mode_handler.dart';
import 'handlers/quick_scan_mode_handler.dart';
import 'handlers/search_scan_mode_handler.dart';
import 'handlers/set_tag_scan_mode_handler.dart';
import 'scan_mode.dart';
import 'scan_mode_handler.dart';
import 'scan_outcome.dart';

/// Обработка всех NFC-сканов приложения.
///
/// Держит текущий режим (FR-150), гасит повтор одной и той же метки за
/// 1 секунду (FR-151) и отдаёт результат скана экрану через [outcomes].
/// Логика конкретных режимов вынесена в [ScanModeHandler]-стратегии.
class ScanController extends ChangeNotifier {
  ScanController({
    required this.scanner,
    required this.store,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       _normalHandler = NormalScanModeHandler(store: store),
       _searchHandler = SearchScanModeHandler(store: store),
       _neighborsHandler = NeighborsScanModeHandler(store: store),
       _quickHandler = QuickScanModeHandler(store: store),
       _setTagHandler = SetTagScanModeHandler(store: store) {
    _subscription = scanner.uids.listen(_onUid);
  }

  /// Окно подавления повтора той же метки (FR-151).
  static const Duration repeatWindow = Duration(seconds: 1);

  /// Окно подавления повтора в режиме поиска «Бинго».
  static const Duration searchRepeatWindow = Duration(milliseconds: 800);

  final NfcScanner scanner;
  final CatalogStore store;
  final DateTime Function() _now;
  final ScanModeHandler<NormalScanMode> _normalHandler;
  final ScanModeHandler<SearchScanMode> _searchHandler;
  final ScanModeHandler<NeighborsScanMode> _neighborsHandler;
  final ScanModeHandler<QuickScanMode> _quickHandler;
  final ScanModeHandler<SetTagScanMode> _setTagHandler;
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
    final Duration window = _mode is SearchScanMode
        ? searchRepeatWindow
        : repeatWindow;
    if (last != null && now.difference(last) < window) {
      final Entity? scanned =
          store.boxByNfcUid(uid) ?? store.anchorByNfcUid(uid);
      _outcomes.add(RepeatScanOutcome(uid: uid, time: now, scanned: scanned));
      return;
    }
    _lastAccepted[uid] = now;
    _pruneAccepted(now);
    final ScanOutcome? outcome = _handle(uid, now);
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

  ScanOutcome? _handle(String uid, DateTime now) {
    final ScanMode mode = _mode;
    final ScanModeResult result = switch (mode) {
      NormalScanMode() => _normalHandler.handle(mode, uid, now),
      SearchScanMode() => _searchHandler.handle(mode, uid, now),
      NeighborsScanMode() => _neighborsHandler.handle(mode, uid, now),
      QuickScanMode() => _quickHandler.handle(mode, uid, now),
      SetTagScanMode() => _setTagHandler.handle(mode, uid, now),
    };
    if (result.stopMode) {
      _setMode(const NormalScanMode());
    }
    return result.outcome;
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    _outcomes.close();
    super.dispose();
  }
}
