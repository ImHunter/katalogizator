import 'package:flutter/foundation.dart';

/// Режим обработки сканов NFC.
///
/// Одновременно действует только один режим (FR-150): обычный, поиск «Бинго»,
/// определение соседей или привязка вещи.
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

/// Режим привязки вещи к коробке или якорю (FR-143…FR-149).
final class BindingScanMode extends ScanMode {
  const BindingScanMode(this.itemId);

  final String itemId;

  @override
  bool operator ==(Object other) =>
      other is BindingScanMode && other.itemId == itemId;

  @override
  int get hashCode => Object.hash(runtimeType, itemId);
}
