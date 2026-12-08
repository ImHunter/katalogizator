import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/partition.dart';
import 'package:katalogizator/data/models/shoe_pair.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';

CatalogStore _storeWithShelf() {
  final CatalogStore store = CatalogStore();
  store.addPartition('Перегородка 1', nfcTagId: 'P-1');
  store.addPartition('Перегородка 2', nfcTagId: 'P-2');
  return store;
}

void main() {
  group('перегородки', () {
    test('нумеруются слева направо по порядку добавления', () {
      final CatalogStore store = _storeWithShelf();
      expect(store.partitions.map((Partition p) => p.orderIndex), <int>[0, 1]);
      expect(store.partitions.map((Partition p) => p.label),
          <String>['Перегородка 1', 'Перегородка 2']);
    });

    test('ищутся по метке', () {
      final CatalogStore store = _storeWithShelf();
      expect(store.partitionByTag('P-1')?.label, 'Перегородка 1');
      expect(store.partitionByTag('нет-такой'), isNull);
    });

    test('нельзя удалить перегородку, к которой привязаны коробки', () {
      final CatalogStore store = _storeWithShelf();
      final Partition partition = store.partitions.first;
      store.addBox(label: 'Коробка 1', partitionId: partition.id, nfcTagId: 'B-1');

      expect(() => store.removePartition(partition.id), throwsStateError);
    });
  });

  group('коробки', () {
    test('коробка без метки не создаётся', () {
      final CatalogStore store = _storeWithShelf();
      final String partitionId = store.partitions.first.id;

      expect(
        () => store.addBox(label: 'Коробка 1', partitionId: partitionId, nfcTagId: ' ')
        ,
        throwsArgumentError,
      );
    });

    test('коробка без существующей перегородки не создаётся', () {
      final CatalogStore store = _storeWithShelf();

      expect(
        () => store.addBox(label: 'Коробка 1', partitionId: 'нет', nfcTagId: 'B-1'),
        throwsStateError,
      );
    });

    test('метка уникальна между коробками', () {
      final CatalogStore store = _storeWithShelf();
      final String partitionId = store.partitions.first.id;
      store.addBox(label: 'Коробка 1', partitionId: partitionId, nfcTagId: 'B-1');

      expect(
        () => store.addBox(label: 'Коробка 2', partitionId: partitionId, nfcTagId: 'B-1'),
        throwsStateError,
      );
    });

    test('метка ищется и отдаёт свою коробку', () {
      final CatalogStore store = _storeWithShelf();
      final String partitionId = store.partitions.first.id;
      final Box box = store.addBox(
        label: 'Коробка 7',
        partitionId: partitionId,
        nfcTagId: 'B-7',
      );

      expect(store.boxByTag('B-7')?.id, box.id);
      expect(store.findByTag('B-7'), isA<Box>());
    });

    test('нельзя удалить коробку, в которой лежат пары', () {
      final CatalogStore store = _storeWithShelf();
      final Box box = store.addBox(
        label: 'Коробка 1',
        partitionId: store.partitions.first.id,
        nfcTagId: 'B-1',
      );
      store.addShoe(name: 'Кроссовки', boxId: box.id);

      expect(() => store.removeBox(box.id), throwsStateError);
    });
  });

  group('пары обуви', () {
    late CatalogStore store;
    late Box firstBox;
    late Box secondBox;

    setUp(() {
      store = _storeWithShelf();
      final String partitionId = store.partitions.first.id;
      firstBox = store.addBox(
        label: 'Коробка 1',
        partitionId: partitionId,
        nfcTagId: 'B-1',
      );
      secondBox = store.addBox(
        label: 'Коробка 2',
        partitionId: partitionId,
        nfcTagId: 'B-2',
      );
    });

    test('пара без коробки не создаётся', () {
      expect(
        () => store.addShoe(name: 'Кроссовки', boxId: 'нет-такой'),
        throwsStateError,
      );
    });

    test('перекладывание меняет коробку одним присваиванием', () {
      final ShoePair shoe =
          store.addShoe(name: 'Кроссовки белые', boxId: firstBox.id);

      store.moveShoe(shoe.id, secondBox.id);

      expect(store.shoeById(shoe.id)?.boxId, secondBox.id);
      expect(store.shoesIn(firstBox.id), isEmpty);
      expect(store.shoesIn(secondBox.id), hasLength(1));
    });

    test('счётчик пар в коробке', () {
      store.addShoe(name: 'Кроссовки', boxId: firstBox.id);
      store.addShoe(name: 'Ботинки', boxId: firstBox.id);

      expect(store.shoeCount(firstBox.id), 2);
      expect(store.shoeCount(secondBox.id), 0);
    });

    test('поиск по названию без учёта регистра', () {
      store.addShoe(name: 'Кроссовки белые', boxId: firstBox.id);
      store.addShoe(name: 'Ботинки зимние', boxId: secondBox.id);

      expect(store.searchShoes('кросс'), hasLength(1));
      expect(store.searchShoes('ЗИМН'), hasLength(1));
      expect(store.searchShoes(''), hasLength(2));
    });
  });

  group('файл каталога', () {
    test('JSON переживает сохранение и восстановление', () {
      final CatalogStore store = _storeWithShelf();
      final Box box = store.addBox(
        label: 'Коробка 12',
        partitionId: store.partitions.first.id,
        nfcTagId: 'B-12',
        description: 'Зимняя обувь',
      );
      store.addShoe(
        name: 'Сапоги',
        boxId: box.id,
        photoPath: 'photos/sapogi.jpg',
      );

      final String json = store.toJsonString();
      final CatalogStore restored = CatalogStore.fromJsonString(json);

      expect(restored.partitions, hasLength(2));
      expect(restored.boxes.single.label, 'Коробка 12');
      expect(restored.boxes.single.nfcTagId, 'B-12');
      expect(restored.shoes.single.name, 'Сапоги');
      expect(restored.shoes.single.photoPath, 'photos/sapogi.jpg');
      expect(restored.shoes.single.boxId, restored.boxes.single.id);
    });

    test('импорт заменяет содержимое целиком', () {
      final CatalogStore source = _storeWithShelf();
      source.addBox(
        label: 'Коробка 1',
        partitionId: source.partitions.first.id,
        nfcTagId: 'B-1',
      );

      final CatalogStore target = CatalogStore();
      target.addPartition('Старая перегородка');
      target.replaceWith(source);

      expect(target.partitions, hasLength(2));
      expect(target.boxes, hasLength(1));
      expect(
        target.partitions.map((Partition p) => p.label),
        isNot(contains('Старая перегородка')),
      );
    });
  });

  group('теги', () {
    late CatalogStore store;
    late TagType seasonType;
    late TagType ownerType;
    late Tag summer;
    late Tag winter;
    late Tag sveta;
    late Box box;

    setUp(() {
      store = _storeWithShelf();
      box = store.addBox(
        label: 'Коробка 1',
        partitionId: store.partitions.first.id,
        nfcTagId: 'B-1',
      );
      seasonType = store.addTagType('Сезон');
      ownerType = store.addTagType('Владелец');
      summer = store.addTag(tagTypeId: seasonType.id, name: 'Летняя');
      winter = store.addTag(tagTypeId: seasonType.id, name: 'Зимняя');
      sveta = store.addTag(tagTypeId: ownerType.id, name: 'Светина');
    });

    test('виды тегов и значения группируются', () {
      expect(
        store.tagTypes.map((TagType type) => type.name),
        <String>['Владелец', 'Сезон'],
      );
      expect(
        store.tagsOfType(seasonType.id).map((Tag tag) => tag.name),
        <String>['Зимняя', 'Летняя'],
      );
    });

    test('повтор вида тегов запрещён', () {
      expect(() => store.addTagType('Сезон'), throwsStateError);
    });

    test('повтор тега внутри вида запрещён', () {
      expect(
        () => store.addTag(tagTypeId: seasonType.id, name: 'Летняя'),
        throwsStateError,
      );
    });

    test('у пары может быть несколько тегов разных видов', () {
      final ShoePair shoe = store.addShoe(
        name: 'Босоножки',
        boxId: box.id,
        tagIds: <String>[summer.id, sveta.id],
      );

      expect(
        store.tagsOfShoe(shoe.id).map((Tag tag) => tag.name),
        <String>['Летняя', 'Светина'],
      );
    });

    test('два тега одного вида у пары запрещены', () {
      expect(
        () => store.addShoe(
          name: 'Босоножки',
          boxId: box.id,
          tagIds: <String>[summer.id, winter.id],
        ),
        throwsStateError,
      );

      final ShoePair shoe = store.addShoe(name: 'Балетки', boxId: box.id);
      expect(
        () => store.setShoeTags(shoe.id, <String>[summer.id, winter.id]),
        throwsStateError,
      );
    });

    test('тег неизвестного вида не принимается', () {
      expect(
        () => store.addShoe(name: 'Босоножки', boxId: box.id, tagIds: <String>['нет']),
        throwsStateError,
      );
    });

    test('setShoeTags заменяет набор тегов', () {
      final ShoePair shoe = store.addShoe(
        name: 'Сапоги',
        boxId: box.id,
        tagIds: <String>[winter.id],
      );

      store.setShoeTags(shoe.id, <String>[summer.id, sveta.id]);

      expect(store.shoeById(shoe.id)!.tagIds, <String>[summer.id, sveta.id]);
    });

    test('фильтрация по тегам', () {
      store.addShoe(
        name: 'Босоножки',
        boxId: box.id,
        tagIds: <String>[summer.id, sveta.id],
      );
      store.addShoe(
        name: 'Сапоги',
        boxId: box.id,
        tagIds: <String>[winter.id],
      );

      expect(store.shoesWithTag(summer.id).single.name, 'Босоножки');
      expect(
        store.shoesWithAnyTag(<String>[summer.id, winter.id]),
        hasLength(2),
      );
    });

    test('удаление тега снимает его с пар', () {
      final ShoePair shoe = store.addShoe(
        name: 'Босоножки',
        boxId: box.id,
        tagIds: <String>[summer.id, sveta.id],
      );

      store.removeTag(summer.id);

      expect(store.shoeById(shoe.id)!.tagIds, <String>[sveta.id]);
    });

    test('удаление вида тегов снимает его значения с пар', () {
      final ShoePair shoe = store.addShoe(
        name: 'Босоножки',
        boxId: box.id,
        tagIds: <String>[summer.id, sveta.id],
      );

      store.removeTagType(seasonType.id);

      expect(store.shoeById(shoe.id)!.tagIds, <String>[sveta.id]);
      expect(store.tagsOfType(seasonType.id), isEmpty);
    });

    test('теги переживают JSON', () {
      store.addShoe(
        name: 'Босоножки',
        boxId: box.id,
        tagIds: <String>[summer.id],
      );

      final CatalogStore restored =
          CatalogStore.fromJsonString(store.toJsonString());

      expect(restored.tagTypes, hasLength(2));
      expect(restored.tags, hasLength(3));
      expect(restored.shoes.single.tagIds, <String>[summer.id]);
    });
  });
}
