import 'catalog_store.dart';
import 'group_ranker.dart';
import 'item_sorter.dart';
import 'models/anchor.dart';
import 'models/box.dart';
import 'models/entity.dart';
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
  GroupRanker? groupRanker,
  EntityKind depth = EntityKind.item,
  bool showEmptyLevels = true,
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
    final Anchor? anchor = onlyBox.anchorId == null
        ? null
        : anchorsById[onlyBox.anchorId];
    visibleAnchors = anchor == null ? const <Anchor>[] : <Anchor>[anchor];
  } else {
    visibleAnchors =
        anchors
            .where(
              (Anchor anchor) =>
                  onlyAnchorId == null || anchor.id == onlyAnchorId,
            )
            .toList()
          ..sort(_compareAnchors);
  }

  final List<Box> visibleBoxes;
  if (onlyBox != null) {
    visibleBoxes = <Box>[onlyBox];
  } else if (onlyAnchorId != null) {
    visibleBoxes =
        boxes.where((Box box) => box.anchorId == onlyAnchorId).toList()
          ..sort(_compareBoxes);
  } else {
    visibleBoxes = List<Box>.of(boxes)..sort(_compareBoxes);
  }

  if (depth == EntityKind.anchor) {
    // На глубине «Якорь» показываем все якоря, без коробок и вещей.
    return CatalogTree(<AnchorNode>[
      for (final Anchor anchor in visibleAnchors)
        AnchorNode(anchor: anchor, boxes: const <BoxNode>[]),
    ]);
  }
  if (depth == EntityKind.box) {
    // На глубине «Коробка» показываем все якоря и коробки, даже пустые:
    // в этом режиме вещи не выводятся и не определяют видимость.
    final List<AnchorNode> shallow = <AnchorNode>[
      for (final Anchor anchor in visibleAnchors)
        AnchorNode(
          anchor: anchor,
          boxes: <BoxNode>[
            for (final Box box in visibleBoxes)
              if (box.anchorId == anchor.id)
                BoxNode(box: box, items: const <Item>[]),
          ],
        ),
    ];
    if (onlyAnchorId == null) {
      final bool onlyBoxAnchored = onlyBox != null && visibleAnchors.isNotEmpty;
      if (onlyBox == null || !onlyBoxAnchored) {
        final List<BoxNode> orphans = <BoxNode>[
          for (final Box box in visibleBoxes)
            if (box.anchorId == null || !anchorsById.containsKey(box.anchorId))
              BoxNode(box: box, items: const <Item>[]),
        ];
        if (orphans.isNotEmpty) {
          shallow.add(AnchorNode(anchor: null, boxes: orphans));
        }
      }
    }
    return CatalogTree(shallow);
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
            (showEmptyLevels || (itemsByBox[box.id]?.isNotEmpty ?? false)))
          BoxNode(
            box: box,
            items: sorter.sort(itemsByBox[box.id] ?? const <Item>[]),
          ),
    ];
    // Вещь, привязанная прямо к якорю, лежит под ним в группе «Без коробки».
    if (onlyBox == null) {
      final List<Item> direct = itemsByAnchor[anchor.id] ?? const <Item>[];
      if (direct.isNotEmpty) {
        nodes.add(BoxNode(box: null, items: sorter.sort(direct)));
      }
    }
    if (nodes.isEmpty && !showEmptyLevels) {
      continue;
    }
    if (groupRanker != null) {
      nodes.sort(
        (BoxNode a, BoxNode b) =>
            _compareRankedBoxNodes(a, b, anchor, groupRanker),
      );
    }
    result.add(AnchorNode(anchor: anchor, boxes: nodes));
  }

  // Каталог одной коробки без якоря: показываем её отдельной веткой
  // «Без якоря», иначе её собственный каталог остался бы пустым.
  if (onlyBox != null && visibleAnchors.isEmpty) {
    final List<Item> boxItems = itemsByBox[onlyBox.id] ?? const <Item>[];
    if (showEmptyLevels || boxItems.isNotEmpty) {
      result.add(
        AnchorNode(
          anchor: null,
          boxes: <BoxNode>[BoxNode(box: onlyBox, items: sorter.sort(boxItems))],
        ),
      );
    }
  }

  // «Без якоря»: коробки без якоря и вещи без привязки. В режиме «по якорю»
  // и «по коробке» этого уровня нет.
  if (onlyBox == null && onlyAnchorId == null) {
    final List<BoxNode> orphans = <BoxNode>[
      for (final Box box in visibleBoxes)
        if ((box.anchorId == null || !anchorIds.contains(box.anchorId)) &&
            (showEmptyLevels || (itemsByBox[box.id]?.isNotEmpty ?? false)))
          BoxNode(
            box: box,
            items: sorter.sort(itemsByBox[box.id] ?? const <Item>[]),
          ),
    ];
    if (unbound.isNotEmpty) {
      orphans.add(BoxNode(box: null, items: sorter.sort(unbound)));
    }
    if (orphans.isNotEmpty) {
      if (groupRanker != null) {
        orphans.sort(
          (BoxNode a, BoxNode b) =>
              _compareRankedBoxNodes(a, b, null, groupRanker),
        );
      }
      result.add(AnchorNode(anchor: null, boxes: orphans));
    }
  }

  if (groupRanker != null) {
    result.sort(
      (AnchorNode a, AnchorNode b) =>
          _compareRankedAnchorNodes(a, b, groupRanker),
    );
  }

  return CatalogTree(result);
}

/// Вес группы без совпадений — максимальный, чтобы уйти вниз.
const int _noRank = 1 << 20;

int _rankValue(int? rank) => rank ?? _noRank;

int _boxNodeRank(BoxNode node, Anchor? anchor, GroupRanker ranker) {
  final Box? box = node.box;
  if (box != null) {
    return _rankValue(ranker.boxRank(box.id));
  }
  if (anchor == null) {
    return _rankValue(ranker.unboundRank);
  }
  return _rankValue(ranker.directRank(anchor.id));
}

/// Сравнение коробок внутри якоря: сначала лучшие совпадения, затем обычный
/// порядок (название, затем NFC-код); «Без коробки» — последней.
int _compareRankedBoxNodes(
  BoxNode a,
  BoxNode b,
  Anchor? anchor,
  GroupRanker ranker,
) {
  final int rankA = _boxNodeRank(a, anchor, ranker);
  final int rankB = _boxNodeRank(b, anchor, ranker);
  if (rankA != rankB) {
    return rankA.compareTo(rankB);
  }
  final Box? boxA = a.box;
  final Box? boxB = b.box;
  if (boxA == null) {
    return 1;
  }
  if (boxB == null) {
    return -1;
  }
  return _compareBoxes(boxA, boxB);
}

int _anchorNodeRank(AnchorNode node, GroupRanker ranker) {
  int? best;
  for (final BoxNode boxNode in node.boxes) {
    final int rank = _boxNodeRank(boxNode, node.anchor, ranker);
    if (best == null || rank < best) {
      best = rank;
    }
  }
  return _rankValue(best);
}

/// Сравнение якорей: по лучшему совпадению, затем обычный порядок;
/// «Без якоря» — последним.
int _compareRankedAnchorNodes(AnchorNode a, AnchorNode b, GroupRanker ranker) {
  final int rankA = _anchorNodeRank(a, ranker);
  final int rankB = _anchorNodeRank(b, ranker);
  if (rankA != rankB) {
    return rankA.compareTo(rankB);
  }
  if (a.anchor == null) {
    return 1;
  }
  if (b.anchor == null) {
    return -1;
  }
  return _compareAnchors(a.anchor!, b.anchor!);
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

int _compareLevels(String? aTitle, String? aUid, String? bTitle, String? bUid) {
  if (aTitle != null && bTitle != null) {
    return _sortKey(aTitle).compareTo(_sortKey(bTitle));
  }
  if (aTitle != null) {
    return -1;
  }
  if (bTitle != null) {
    return 1;
  }
  return _sortKey(aUid ?? '').compareTo(_sortKey(bUid ?? ''));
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
    bool rankGroups = false,
    EntityKind depth = EntityKind.item,
  }) {
    // Фильтр по сущности мог устареть: её удалили, пока виджет был открыт.
    // Тогда показываем всё, иначе экран останется пустым навсегда.
    final String? liveAnchorId =
        onlyAnchorId != null && anchorById(onlyAnchorId) != null
        ? onlyAnchorId
        : null;
    final String? liveBoxId = onlyBoxId != null && boxById(onlyBoxId) != null
        ? onlyBoxId
        : null;
    final bool full = depth == EntityKind.item;
    final List<Item> ranked = full
        ? searchItemsRanked(query, tagIds: tagIds)
        : const <Item>[];
    return buildCatalogTree(
      anchors: anchors,
      boxes: boxes,
      items: ranked,
      onlyAnchorId: liveAnchorId,
      onlyBoxId: liveBoxId,
      sorter: sorter,
      groupRanker: full && rankGroups ? GroupRanker(ranked) : null,
      depth: depth,
      showEmptyLevels: query.trim().isEmpty && tagIds.isEmpty,
    );
  }
}
