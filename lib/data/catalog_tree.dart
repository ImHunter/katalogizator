import 'models/item.dart';
import 'models/nfc_tag.dart';
import 'catalog_store.dart';

/// Иерархия каталога: якорь → коробки → вещи.
///
/// Отдельной сущности «коробка» нет — уровни строятся по меткам. Группа без
/// метки (`null`) означает уровень «Без якоря» или «Без коробки».
class CatalogTree {
  const CatalogTree(this.anchors);

  final List<AnchorNode> anchors;

  bool get isEmpty => anchors.isEmpty;
}

/// Якорь и его коробки. `anchor == null` — уровень «Без якоря».
class AnchorNode {
  const AnchorNode({required this.anchor, required this.boxes});

  final NfcTag? anchor;
  final List<BoxNode> boxes;
}

/// Коробка и её вещи. `box == null` — уровень «Без коробки».
class BoxNode {
  const BoxNode({required this.box, required this.items});

  final NfcTag? box;
  final List<Item> items;
}

/// Строит иерархию из уже отфильтрованных вещей.
///
/// [tags] — весь реестр меток, [items] — вещи в нужном порядке (результат
/// поиска). Если задан [onlyGeoTagId] или [onlyBoxTagId], остаётся только
/// соответствующая ветка. Пустые уровни отбрасываются.
CatalogTree buildCatalogTree({
  required List<NfcTag> tags,
  required List<Item> items,
  String? onlyGeoTagId,
  String? onlyBoxTagId,
}) {
  final Map<String, NfcTag> tagsById = <String, NfcTag>{
    for (final NfcTag tag in tags) tag.id: tag,
  };

  final List<NfcTag> anchors = tags
      .where((NfcTag tag) => tag.isGeo)
      .where((NfcTag tag) =>
          onlyGeoTagId == null || onlyGeoTagId == tag.id)
      .toList()
    ..sort(_compareTags);

  final List<NfcTag> boxes = tags
      .where((NfcTag tag) => tag.isBox)
      .where((NfcTag tag) => onlyBoxTagId == null || tag.id == onlyBoxTagId)
      .where((NfcTag tag) =>
          onlyGeoTagId == null || tag.geoTagId == onlyGeoTagId)
      .toList()
    ..sort(_compareTags);

  // Вещи раскладываем по меткам коробок; всё, что не попало в выбранную ветку,
  // отбрасываем.
  final Map<String, List<Item>> itemsByBox = <String, List<Item>>{};
  for (final Item item in items) {
    final String? boxTagId = item.boxTagId;
    if (boxTagId == null) {
      continue;
    }
    if (!tagsById.containsKey(boxTagId)) {
      continue;
    }
    if (onlyBoxTagId != null && boxTagId != onlyBoxTagId) {
      continue;
    }
    itemsByBox.putIfAbsent(boxTagId, () => <Item>[]).add(item);
  }

  final List<AnchorNode> result = <AnchorNode>[];

  for (final NfcTag anchor in anchors) {
    final List<BoxNode> anchorBoxes = <BoxNode>[];
    for (final NfcTag box in boxes) {
      if (box.geoTagId != anchor.id) {
        continue;
      }
      final List<Item> boxItems = itemsByBox[box.id] ?? const <Item>[];
      if (boxItems.isEmpty) {
        continue;
      }
      anchorBoxes.add(BoxNode(box: box, items: boxItems));
    }
    if (anchorBoxes.isEmpty) {
      continue;
    }
    result.add(AnchorNode(anchor: anchor, boxes: anchorBoxes));
  }

  // «Без якоря»: коробки, у которых района нет или он указывает в пустоту.
  final List<BoxNode> orphanBoxes = <BoxNode>[];
  for (final NfcTag box in boxes) {
    final bool hasAnchor =
        box.geoTagId != null && tagsById[box.geoTagId]?.isGeo == true;
    if (hasAnchor) {
      continue;
    }
    final List<Item> boxItems = itemsByBox[box.id] ?? const <Item>[];
    if (boxItems.isEmpty) {
      continue;
    }
    orphanBoxes.add(BoxNode(box: box, items: boxItems));
  }

  // Вещи без коробки — в «Без якоря» → «Без коробки».
  final List<Item> boxless = <Item>[
    for (final Item item in items)
      if (item.boxTagId == null || !tagsById.containsKey(item.boxTagId))
        item,
  ];

  if (onlyGeoTagId != null || onlyBoxTagId != null) {
    // В выбранной ветке вещей без коробки быть не может.
    if (orphanBoxes.isNotEmpty) {
      result.add(AnchorNode(anchor: null, boxes: orphanBoxes));
    }
    return CatalogTree(result);
  }

  if (boxless.isNotEmpty) {
    orphanBoxes.add(BoxNode(box: null, items: boxless));
  }

  if (orphanBoxes.isNotEmpty) {
    result.add(AnchorNode(anchor: null, boxes: orphanBoxes));
  }

  return CatalogTree(result);
}

/// Сортировка меток: сначала названные и описанные — по алфавиту названия,
/// затем безымянные — по UID метки.
int _compareTags(NfcTag a, NfcTag b) {
  final String? aTitle = tagTitle(a);
  final String? bTitle = tagTitle(b);
  if (aTitle != null && bTitle != null) {
    return _sortKey(aTitle).compareTo(_sortKey(bTitle));
  }
  if (aTitle != null) {
    return -1;
  }
  if (bTitle != null) {
    return 1;
  }
  return _sortKey(a.uid).compareTo(_sortKey(b.uid));
}

/// Название метки для показа: подпись, затем описание; `null` — названия нет,
/// тогда показывается UID.
String? tagTitle(NfcTag tag) {
  if (tag.label.trim().isNotEmpty) {
    return tag.label.trim();
  }
  if (tag.description.trim().isNotEmpty) {
    return tag.description.trim();
  }
  return null;
}

String _sortKey(String value) => value.toLowerCase().replaceAll('ё', 'е');

/// Строит иерархию по текущему состоянию каталога.
extension CatalogTreeBuilder on CatalogStore {
  CatalogTree catalogTree({
    String query = '',
    List<String> tagIds = const <String>[],
    String? onlyGeoTagId,
    String? onlyBoxTagId,
  }) {
    return buildCatalogTree(
      tags: nfcTags,
      items: searchItemsRanked(query, tagIds: tagIds),
      onlyGeoTagId: onlyGeoTagId,
      onlyBoxTagId: onlyBoxTagId,
    );
  }
}
