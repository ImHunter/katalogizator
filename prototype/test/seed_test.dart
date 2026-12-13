import 'package:flutter_test/flutter_test.dart';
import 'package:katalogizator/data/catalog_store.dart';

import 'package:katalogizator_prototype/seed.dart';

void main() {
  test('сид наполняет пустой каталог', () async {
    final CatalogStore store = CatalogStore();

    await seedIfEmpty(store);

    expect(store.anchors, hasLength(3));
    expect(store.boxes, hasLength(6));
    expect(store.items, hasLength(14));
    expect(store.tagTypes, hasLength(3));
    expect(store.tags, hasLength(7));
  });

  test('соседство в сиде симметрично', () async {
    final CatalogStore store = CatalogStore();
    await seedIfEmpty(store);

    final first = store.anchors.firstWhere((a) => a.name == 'Левый отсек');
    final second = store.anchors.firstWhere((a) => a.name == 'Правый отсек');

    expect(first.neighborIds, contains(second.id));
    expect(second.neighborIds, contains(first.id));
  });

  test('повторный сид ничего не дублирует', () async {
    final CatalogStore store = CatalogStore();
    await seedIfEmpty(store);
    final int items = store.items.length;

    await seedIfEmpty(store);

    expect(store.items, hasLength(items));
  });
}
