import 'models/item.dart';

/// Сортировка вещей внутри одной коробки.
///
/// Дерево каталога (якорь → коробка → вещь) не меняется: сортировщик
/// переставляет только вещи в коробке. Новый вариант — наследник с [sort].
abstract class ItemSorter {
  const ItemSorter();

  List<Item> sort(List<Item> items);

  /// Ключ сравнения: без регистра, «ё» приравнена к «е».
  static String key(String value) =>
      value.toLowerCase().replaceAll('ё', 'е');
}

/// Сохраняет порядок, в котором вещи пришли из поиска.
///
/// Это порядок FR-14: сначала совпадения по всем слогам, затем группы
/// по одному слогу, внутри группы — по алфавиту.
class AsIsItemSorter extends ItemSorter {
  const AsIsItemSorter();

  @override
  List<Item> sort(List<Item> items) => List<Item>.unmodifiable(items);
}

/// По алфавиту наименований, без учёта регистра и «ё».
class NameItemSorter extends ItemSorter {
  const NameItemSorter();

  @override
  List<Item> sort(List<Item> items) {
    return List<Item>.of(items)
      ..sort((Item a, Item b) =>
          ItemSorter.key(a.name).compareTo(ItemSorter.key(b.name)));
  }
}

/// Сначала недавно изменённые.
class UpdatedItemSorter extends ItemSorter {
  const UpdatedItemSorter();

  @override
  List<Item> sort(List<Item> items) {
    return List<Item>.of(items)
      ..sort((Item a, Item b) => b.updatedAt.compareTo(a.updatedAt));
  }
}
