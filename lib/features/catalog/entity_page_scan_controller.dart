import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../application/scan/scan_controller.dart';
import '../../application/scan/scan_mode.dart';
import '../../application/scan/scan_outcome.dart';
import '../../data/catalog_undo.dart';
import '../../data/models/item.dart';

/// Состояние NFC-поиска и журнала на карточке одной сущности.
///
/// Контроллер слушает общий поток сканов и оставляет странице только
/// отображение журнала и реакции на события (снэкбары, отмену).
class EntityPageScanController {
  EntityPageScanController({
    required this.scan,
    required this.entityId,
    required this.onChanged,
    required this.onSearchHeat,
    required this.onQuickScanSuccess,
    required this.onQuickScanMiss,
  }) {
    _outcomes = scan.outcomes.listen(_onOutcome);
  }

  final ScanController scan;
  final String entityId;

  /// Журнал изменился (странице нужно перерисоваться).
  final VoidCallback onChanged;

  /// Скан в режиме поиска дал вердикт: пора показать индикатор теплоты.
  final void Function(SearchHeat heat) onSearchHeat;

  /// Быстрый скан применил привязку; `undo` может быть `null`.
  final void Function(CatalogUndo? undo) onQuickScanSuccess;

  /// Быстрый скан не нашёл подходящую метку.
  final void Function(QuickScanMode mode) onQuickScanMiss;

  final List<Object> journal = <Object>[];
  bool _journalOpen = false;
  StreamSubscription<ScanOutcome>? _outcomes;

  void dispose() {
    _outcomes?.cancel();
  }

  void _onOutcome(ScanOutcome outcome) {
    if (outcome is SearchScanOutcome) {
      if (!_journalOpen) {
        return;
      }
      journal.insert(0, outcome);
      _trimJournal();
      onSearchHeat(outcome.heat);
      onChanged();
      return;
    }
    if (outcome is RepeatScanOutcome) {
      final ScanMode mode = scan.mode;
      if (!_journalOpen || mode is! SearchScanMode || mode.itemId != entityId) {
        return;
      }
      journal.insert(0, outcome);
      _trimJournal();
      onChanged();
      return;
    }
    if (outcome is QuickScanSuccessOutcome) {
      if (outcome.mode.targetId != entityId) {
        return;
      }
      onQuickScanSuccess(outcome.undo);
      return;
    }
    if (outcome is QuickScanMissOutcome) {
      final ScanMode mode = scan.mode;
      if (mode is QuickScanMode && mode == outcome.mode) {
        onQuickScanMiss(outcome.mode);
      }
    }
  }

  void _trimJournal() {
    if (journal.length > 20) {
      journal.removeRange(20, journal.length);
    }
  }

  /// Включает поиск «Бинго» для вещи.
  void startSearch(Item item) {
    if (!scan.startSearch(item.id)) {
      return;
    }
    journal.clear();
    _journalOpen = true;
    onChanged();
  }

  /// Переключает быстрый скан поля карточки.
  void toggleQuickScan(QuickScanMode mode) {
    if (scan.mode == mode) {
      scan.stopMode();
      return;
    }
    scan.startQuickScan(mode);
  }
}
