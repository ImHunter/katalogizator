import '../../data/catalog_store.dart';
import '../../data/item_sorter.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../data/models/item.dart';

/// Одна вещь на экране содержимого и сущность, в которой она лежит.
class EntityContentsEntry {
  const EntityContentsEntry({required this.item, required this.container});

  final Item item;

  /// Коробка или якорь, которые показываются под названием вещи.
  final Entity container;
}

/// Вещи, ассоциированные с коробкой или якорем, по алфавиту названия.
///
/// У коробки — только её вещи. У якоря — вещи всех его коробок и вещи,
/// привязанные прямо к якорю; соседние якоря не входят. Пустые коробки
/// строк не дают.
List<EntityContentsEntry> entityContentsEntries(
  CatalogStore store,
  Entity entity,
) {
  final List<EntityContentsEntry> entries = <EntityContentsEntry>[];
  if (entity is Box) {
    for (final Item item in store.itemsInBox(entity.id)) {
      entries.add(EntityContentsEntry(item: item, container: entity));
    }
  } else if (entity is Anchor) {
    for (final Box box in store.boxes) {
      if (box.anchorId != entity.id) {
        continue;
      }
      for (final Item item in store.itemsInBox(box.id)) {
        entries.add(EntityContentsEntry(item: item, container: box));
      }
    }
    for (final Item item in store.items) {
      if (item.boxId == null && item.anchorId == entity.id) {
        entries.add(EntityContentsEntry(item: item, container: entity));
      }
    }
  }
  entries.sort((EntityContentsEntry a, EntityContentsEntry b) {
    final int byName = ItemSorter.key(
      a.item.name,
    ).compareTo(ItemSorter.key(b.item.name));
    return byName != 0 ? byName : a.item.id.compareTo(b.item.id);
  });
  return List<EntityContentsEntry>.unmodifiable(entries);
}

/// Число коробок якоря, включая пустые.
int entityContentsBoxCount(CatalogStore store, Anchor anchor) =>
    store.boxes.where((Box box) => box.anchorId == anchor.id).length;
