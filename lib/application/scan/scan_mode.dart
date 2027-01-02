import 'package:flutter/foundation.dart';

/// Режим обработки сканов NFC.
///
/// Одновременно действует только один режим (FR-150): обычный, поиск «Бинго»,
/// определение соседей или быстрый выбор поля карточки.
@immutable
sealed class ScanMode {
  const ScanMode();
}

/// Обычный режим: навигация и создание сущностей (FR-83, FR-84, FR-122).
final class NormalScanMode extends ScanMode {
  const NormalScanMode();

  @override
  bool operator ==(Object other) => other is NormalScanMode;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Режим поиска «холодно — тепло — горячо» из карточки вещи (FR-21…FR-26).
final class SearchScanMode extends ScanMode {
  const SearchScanMode(this.itemId);

  final String itemId;

  @override
  bool operator ==(Object other) =>
      other is SearchScanMode && other.itemId == itemId;

  @override
  int get hashCode => Object.hash(runtimeType, itemId);
}

/// Режим определения соседей якоря на экране «Соседи» (FR-135…FR-142).
final class NeighborsScanMode extends ScanMode {
  const NeighborsScanMode(this.anchorId);

  final String anchorId;

  @override
  bool operator ==(Object other) =>
      other is NeighborsScanMode && other.anchorId == anchorId;

  @override
  int get hashCode => Object.hash(runtimeType, anchorId);
}

/// Куда попадёт успешный быстрый скан (FR-143…FR-149).
enum QuickScanTarget {
  /// Коробка вещи.
  itemBox,

  /// Якорь вещи.
  itemAnchor,

  /// Якорь коробки в её карточке.
  boxAnchor,
}

/// Быстрый выбор одного поля карточки сканированием (FR-143…FR-149).
///
/// [targetId] — идентификатор вещи или коробки, чьё поле заполняется.
final class QuickScanMode extends ScanMode {
  const QuickScanMode(this.target, this.targetId);

  final QuickScanTarget target;
  final String targetId;

  @override
  bool operator ==(Object other) =>
      other is QuickScanMode &&
      other.target == target &&
      other.targetId == targetId;

  @override
  int get hashCode => Object.hash(runtimeType, target, targetId);
}

/// Режим установки NFC-метки на сущность из её карточки.
///
/// [entityId] — якорь или коробка, которым записывается отсканированный код.
final class SetTagScanMode extends ScanMode {
  const SetTagScanMode(this.entityId);

  final String entityId;

  @override
  bool operator ==(Object other) =>
      other is SetTagScanMode && other.entityId == entityId;

  @override
  int get hashCode => Object.hash(runtimeType, entityId);
}

/// Какие особые режимы требуют не давать экрану гаснуть.
extension ScanModeKeepScreenOn on ScanMode {
  bool get keepsScreenOn => this is SearchScanMode || this is NeighborsScanMode;
}
