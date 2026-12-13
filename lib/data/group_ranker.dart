import 'models/item.dart';

/// Ранжирование уровней дерева при поиске.
///
/// Это отдельная реализация, не вариант [ItemSorter]: тот сортирует вещи
/// внутри коробки, а этот класс решает, какие коробки и якоря поднять выше.
/// Вес группы — позиция её лучшего совпадения в уже ранжированной выдаче:
/// чем меньше, тем выше группа.
class GroupRanker {
  GroupRanker(List<Item> rankedItems) {
    for (int index = 0; index < rankedItems.length; index++) {
      final Item item = rankedItems[index];
      final String? boxId = item.boxId;
      if (boxId != null) {
        final int? current = _boxRanks[boxId];
        if (current == null || index < current) {
          _boxRanks[boxId] = index;
        }
        continue;
      }
      final String? anchorId = item.anchorId;
      if (anchorId != null) {
        final int? current = _anchorRanks[anchorId];
        if (current == null || index < current) {
          _anchorRanks[anchorId] = index;
        }
      } else {
        final int? current = _unboundRank;
        if (current == null || index < current) {
          _unboundRank = index;
        }
      }
    }
  }

  final Map<String, int> _boxRanks = <String, int>{};
  final Map<String, int> _anchorRanks = <String, int>{};
  int? _unboundRank;

  /// Лучшее совпадение в коробке; `null` — совпадений нет.
  int? boxRank(String boxId) => _boxRanks[boxId];

  /// Лучшее совпадение среди вещей, привязанных прямо к якорю.
  int? directRank(String anchorId) => _anchorRanks[anchorId];

  /// Лучшее совпадение среди вещей без привязки.
  int? get unboundRank => _unboundRank;
}
