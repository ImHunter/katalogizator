import '../db/catalog_data.dart';
import '../models/anchor.dart';
import '../models/box.dart';
import '../models/item.dart';
import '../models/tag.dart';

/// Отношение якоря к цели поиска.
enum GeoTagRelation {
  /// Якорь самой вещи — «горячо».
  target,

  /// Сосед якоря цели — «тепло».
  neighbor,

  /// Остальные якоря — «холодно».
  other,
}

/// Запросы только для чтения по снимку каталога.
///
/// Сервис не меняет данные и не знает о хранилище: на вход получает
/// [CatalogData], поэтому его легко использовать в UI и тестах.
class CatalogQueries {
  CatalogQueries(this.data)
    : _anchorsById = <String, Anchor>{
        for (final Anchor anchor in data.anchors) anchor.id: anchor,
      },
      _boxesById = <String, Box>{for (final Box box in data.boxes) box.id: box},
      _itemsById = <String, Item>{
        for (final Item item in data.items) item.id: item,
      },
      _tagsById = <String, Tag>{for (final Tag tag in data.tags) tag.id: tag};

  final CatalogData data;
  final Map<String, Anchor> _anchorsById;
  final Map<String, Box> _boxesById;
  final Map<String, Item> _itemsById;
  final Map<String, Tag> _tagsById;

  /// Ключ для поиска: нижний регистр, «ё» приравнена к «е».
  static String searchKey(String value) =>
      value.toLowerCase().replaceAll('ё', 'е');

  /// Поиск по каталогу: нечёткий по слогам и по тегам.
  ///
  /// Запрос делится на слоги по пробелам. Вещи, где нашлись все слоги, идут
  /// первыми; дальше — группы по одному слогу в алфавитном порядке слогов.
  /// Слоги ищутся в названии и описании вещи, названии её коробки и якоря
  /// (для вещи в коробке — якоря коробки) и названиях её тегов. Внутри группы —
  /// по алфавиту названий. Если переданы теги, вещь должна содержать хотя бы
  /// один из них; по числу совпадений теги не ранжируются.
  List<Item> searchItemsRanked(
    String query, {
    List<String> tagIds = const <String>[],
  }) {
    final Set<String> tokens = searchKey(query)
        .split(RegExp(r'\s+'))
        .where((String token) => token.isNotEmpty)
        .toSet();
    final Set<String> wantedTags = tagIds.toSet();

    bool matchesTags(Item item) =>
        wantedTags.isEmpty || item.tagIds.any(wantedTags.contains);

    final List<Item> candidates = data.items
        .where(matchesTags)
        .toList(growable: false);

    int byName(Item a, Item b) =>
        searchKey(a.name).compareTo(searchKey(b.name));

    if (tokens.isEmpty) {
      final List<Item> all = List<Item>.of(candidates)..sort(byName);
      return List<Item>.unmodifiable(all);
    }

    final Map<String, List<Item>> groups = <String, List<Item>>{};
    for (final Item item in candidates) {
      final String searchText = _searchTextOf(item);
      final List<String> matched =
          tokens.where((String token) => searchText.contains(token)).toList()
            ..sort();
      if (matched.isEmpty) {
        continue;
      }
      final String key = matched.join(' ');
      groups.putIfAbsent(key, () => <Item>[]).add(item);
    }

    final List<String> keys = groups.keys.toList()
      ..sort((String a, String b) {
        final int byCount = b.split(' ').length.compareTo(a.split(' ').length);
        return byCount != 0 ? byCount : a.compareTo(b);
      });

    final List<Item> result = <Item>[];
    for (final String key in keys) {
      final List<Item> group = List<Item>.of(groups[key]!)..sort(byName);
      result.addAll(group);
    }
    return List<Item>.unmodifiable(result);
  }

  /// Простой поиск по названию — обёртка над ранжированным.
  List<Item> searchItems(String query) => searchItemsRanked(query);

  /// Текст вещи для поиска по всем полям (FR-177).
  String _searchTextOf(Item item) {
    final List<String> parts = <String>[item.name, item.description];
    final Box? box = item.boxId == null ? null : _boxesById[item.boxId!];
    if (box != null) {
      parts.add(box.name);
    }
    final String? anchorId = box != null ? box.anchorId : item.anchorId;
    final Anchor? anchor = anchorId == null ? null : _anchorsById[anchorId];
    if (anchor != null) {
      parts.add(anchor.name);
    }
    for (final String tagId in item.tagIds) {
      final Tag? tag = _tagsById[tagId];
      if (tag != null) {
        parts.add(tag.name);
      }
    }
    return searchKey(parts.join(' '));
  }

  /// Соседи якоря.
  List<Anchor> neighborsOf(String anchorId) {
    final Anchor? anchor = _anchorsById[anchorId];
    if (anchor == null) {
      return const <Anchor>[];
    }
    final List<Anchor> result = <Anchor>[];
    for (final String neighborId in anchor.neighborIds) {
      final Anchor? neighbor = _anchorsById[neighborId];
      if (neighbor != null) {
        result.add(neighbor);
      }
    }
    return List<Anchor>.unmodifiable(result);
  }

  /// Отношение якоря к цели поиска: цель, сосед или чужой.
  GeoTagRelation relationTo(String anchorId, String targetAnchorId) {
    if (anchorId == targetAnchorId) {
      return GeoTagRelation.target;
    }
    final Anchor? target = _anchorsById[targetAnchorId];
    if (target != null && target.neighborIds.contains(anchorId)) {
      return GeoTagRelation.neighbor;
    }
    return GeoTagRelation.other;
  }

  /// Вещи в коробке. `null` — вещи без коробки.
  List<Item> itemsInBox(String? boxId) {
    return List<Item>.unmodifiable(
      data.items.where((Item item) => item.boxId == boxId).toList()
        ..sort((Item a, Item b) => a.name.compareTo(b.name)),
    );
  }

  /// Теги вещи.
  List<Tag> tagsOfItem(String itemId) {
    final Item? item = _itemsById[itemId];
    if (item == null) {
      return const <Tag>[];
    }
    final List<Tag> result = <Tag>[];
    for (final String tagId in item.tagIds) {
      final Tag? tag = _tagsById[tagId];
      if (tag != null) {
        result.add(tag);
      }
    }
    return List<Tag>.unmodifiable(result);
  }

  List<Item> itemsWithTag(String tagId) {
    return List<Item>.unmodifiable(
      data.items.where((Item item) => item.tagIds.contains(tagId)).toList()
        ..sort((Item a, Item b) => a.name.compareTo(b.name)),
    );
  }

  List<Item> itemsWithAnyTag(Iterable<String> tagIds) {
    final Set<String> wanted = tagIds.toSet();
    if (wanted.isEmpty) {
      return List<Item>.unmodifiable(
        List<Item>.of(data.items)
          ..sort((Item a, Item b) => a.name.compareTo(b.name)),
      );
    }
    return List<Item>.unmodifiable(
      data.items.where((Item item) => item.tagIds.any(wanted.contains)).toList()
        ..sort((Item a, Item b) => a.name.compareTo(b.name)),
    );
  }
}
