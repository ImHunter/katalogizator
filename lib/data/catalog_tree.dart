import 'catalog_store.dart';
import 'item_sorter.dart';
import 'models/anchor.dart';
import 'models/box.dart';
import 'models/item.dart';

/// Иерархия каталога: якорь → коробки → вещи.
///
/// Уровень без сущности (`null`) означает «Без якоря» или «Без коробки».
class CatalogTree {
  const CatalogTree(this.anchors);

  final List<AnchorNode> anchors;

  bool get isEmpty => anchors.isEmpty;
}

/// Якорь и его коробки. `anchor == null` — уровень «Без якоря».
///
/// В списке [boxes] может быть группа с `box == null` — вещи, привязанные
/// прямо к якорю; она всегда идёт последней.
class AnchorNode {
  const AnchorNode({required this.anchor, required this.boxes});

  final Anchor? anchor;
  final List<BoxNode> boxes;
}

/// Коробка и её вещи. `box == null` — уровень «Без коробки».
class BoxNode {
  const BoxNode({required this.box, required this.items});

  final Box? box;
  final List<Item> items;
}

/// Строит иерархию из уже отфильтрованных вещей.
///
/// [anchors], [boxes] — весь каталог, [items] — вещи в нужном порядке (результат
/// поиска). Если задан [onlyAnchorId] или [onlyBoxId], остаётся только
/// соответствующая ветка. Пустые уровни отбрасываются.
CatalogTree buildCatalogTree({
  required List<Anchor> anchors,
  required List<Box> boxes,
  required List<Item> items,
  String? onlyAnchorId,
  String? onlyBoxId,
  ItemSorter sorter = const AsIsItemSorter(),
}) {
  final Map<String, Anchor> anchorsById = <String, Anchor>{
    for (final Anchor anchor in anchors) anchor.id: anchor,
  };
  final Set<String> anchorIds = anchorsById.keys.toSet();
  final Set<String> boxIds = <String>{for (final Box box in boxes) box.id};

  // В режиме «по коробке» показываем только её и якорь этой коробки.
  Box? onlyBox;
  if (onlyBoxId != null) {
    for (final Box box in boxes) {
      if (box.id == onlyBoxId) {
        onlyBox = box;
        break;
      }
    }
    if (onlyBox == null) {
      return const CatalogTree(<AnchorNode>[]);
    }
  }

  final List<Anchor> visibleAnchors;
  if (onlyBox != null) {
    final Anchor? anchor =
        onlyBox.anchorId == null ? null : anchorsById[onlyBox.anchorId];
    visibleAnchors = anchor == null ? const <Anchor>[] : <Anchor>[anchor];
  } else {
    visibleAnchors = anchors
        .where((Anchor anchor) => onlyAnchorId == null || anchor.id == onlyAnchorId)
        .toList()
      ..sort(_compareAnchors);
  }

  final List<Box> visibleBoxes;
  if (onlyBox != null) {
    visibleBoxes = <Box>[onlyBox];
  } else if (onlyAnchorId != null) {
    visibleBoxes = boxes
        .where((Box box) => box.anchorId == onlyAnchorId)
        .toList()
      ..sort(_compareBoxes);
  } else {
    visibleBoxes = List<Box>.of(boxes)..sort(_compareBoxes);
  }

  // Вещи раскладываем по коробкам и по якорям; всё, что не попало в выбранную
  // ветку, отбрасываем.
  final Map<String, List<Item>> itemsByBox = <String, List<Item>>{};
  final Map<String, List<Item>> itemsByAnchor = <String, List<Item>>{};
  final List<Item> unbound = <Item>[];
  for (final Item item in items) {
    final String? boxId = item.boxId;
    if (boxId != null && boxIds.contains(boxId)) {
      itemsByBox.putIfAbsent(boxId, () => <Item>[]).add(item);
      continue;
    }
    final String? anchorId = item.anchorId;
    if (boxId == null && anchorId != null && anchorIds.contains(anchorId)) {
      itemsByAnchor.putIfAbsent(anchorId, () => <Item>[]).add(item);
      continue;
    }
    // Битая ссылка ведёт себя как отсутствие привязки: вещь не теряется.
    unbound.add(item);
  }

  final List<AnchorNode> result = <AnchorNode>[];
  for (final Anchor anchor in visibleAnchors) {
    final List<BoxNode> nodes = <BoxNode>[
      for (final Box box in visibleBoxes)
        if (box.anchorId == anchor.id &&
            (itemsByBox[box.id]?.isNotEmpty ?? false))
          BoxNode(
            box: box,
            items: sorter.sort(itemsByBox[box.id]!),
          ),
    ];
    // Вещь, привязанная прямо к якорю, лежит под ним в группе «Без коробки».
    if (onlyBox == null) {
      final List<Item> direct = itemsByAnchor[anchor.id] ?? const <Item>[];
      if (direct.isNotEmpty) {
        nodes.add(BoxNode(box: null, items: sorter.sort(direct)));
      }
    }
    if (nodes.isEmpty) {
      continue;
    }
    result.add(AnchorNode(anchor: anchor, boxes: nodes));
  }

  // «Без якоря»: коробки без якоря и вещи без привязки. В режиме «по якорю»
  // и «по коробке» этого уровня нет.
  if (onlyBox == null && onlyAnchorId == null) {
    final List<BoxNode> orphans = <BoxNode>[
      for (final Box box in visibleBoxes)
        if ((box.anchorId == null || !anchorIds.contains(box.anchorId)) &&
            (itemsByBox[box.id]?.isNotEmpty ?? false))
          BoxNode(
            box: box,
            items: sorter.sort(itemsByBox[box.id]!),
          ),
    ];
    if (unbound.isNotEmpty) {
      orphans.add(BoxNode(box: null, items: sorter.sort(unbound)));
    }
    if (orphans.isNotEmpty) {
      result.add(AnchorNode(anchor: null, boxes: orphans));
    }
  }

  return CatalogTree(result);
}

/// Название якоря для показа: наименование, затем описание; `null` — названия
/// нет, тогда показывается NFC-код.
String? anchorTitle(Anchor anchor) => _titleOf(anchor.name, anchor.description);

/// Название коробки для показа: наименование, затем описание; `null` — названия
/// нет, тогда показывается NFC-код.
String? boxTitle(Box box) => _titleOf(box.name, box.description);

String? _titleOf(String name, String description) {
  if (name.trim().isNotEmpty) {
    return name.trim();
  }
  if (description.trim().isNotEmpty) {
    return description.trim();
  }
  return null;
}

/// Сортировка якорей: сначала названные — по алфавиту названия, затем
/// безымянные — по NFC-коду.
int _compareAnchors(Anchor a, Anchor b) =>
    _compareLevels(anchorTitle(a), a.nfcUid, anchorTitle(b), b.nfcUid);

/// Сортировка коробок: сначала названные — по алфавиту названия, затем
/// безымянные — по NFC-коду.
int _compareBoxes(Box a, Box b) =>
    _compareLevels(boxTitle(a), a.nfcUid, boxTitle(b), b.nfcUid);

int _compareLevels(String? aTitle, String aUid, String? bTitle, String bUid) {
  if (aTitle != null && bTitle != null) {
    return _sortKey(aTitle).compareTo(_sortKey(bTitle));
  }
  if (aTitle != null) {
    return -1;
  }
  if (bTitle != null) {
    return 1;
  }
  return _sortKey(aUid).compareTo(_sortKey(bUid));
}

String _sortKey(String value) => value.toLowerCase().replaceAll('ё', 'е');

/// Строит иерархию по текущему состоянию каталога.
extension CatalogTreeBuilder on CatalogStore {
  CatalogTree catalogTree({
    String query = '',
    List<String> tagIds = const <String>[],
    String? onlyAnchorId,
    String? onlyBoxId,
    ItemSorter sorter = const AsIsItemSorter(),
  }) {
    // Фильтр по сущности мог устареть: её удалили, пока виджет был открыт.
    // Тогда показываем всё, иначе экран останется пустым навсегда.
    final String? liveAnchorId = onlyAnchorId != null &&
            anchorById(onlyAnchorId) != null
        ? onlyAnchorId
        : null;
    final String? liveBoxId =
        onlyBoxId != null && boxById(onlyBoxId) != null ? onlyBoxId : null;
    return buildCatalogTree(
      anchors: anchors,
      boxes: boxes,
      items: searchItemsRanked(query, tagIds: tagIds),
      onlyAnchorId: liveAnchorId,
      onlyBoxId: liveBoxId,
      sorter: sorter,
    );
  }
}
