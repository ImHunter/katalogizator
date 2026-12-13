import 'package:katalogizator/data/catalog_store.dart';

/// Наполняет пустую базу тестовыми данными.
///
/// Повторный запуск ничего не дублирует: если каталог не пуст, сид пропускается.
Future<void> seedIfEmpty(CatalogStore store) async {
  if (store.anchors.isNotEmpty || store.boxes.isNotEmpty || store.items.isNotEmpty) {
    return;
  }

  final first = store.addAnchor(
    name: 'Левый отсек',
    nfcUid: '04:A1:00:01',
    description: 'Верхняя полка слева',
  );
  final second = store.addAnchor(
    name: 'Правый отсек',
    nfcUid: '04:A1:00:02',
    description: 'Верхняя полка справа',
  );
  final third = store.addAnchor(name: 'Средняя полка', nfcUid: '04:A1:00:03');

  store.setNeighbors(first.id, <String>[second.id]);
  store.setNeighbors(second.id, <String>[first.id, third.id]);
  store.setNeighbors(third.id, <String>[second.id]);

  final winter = store.addBox(
    name: 'Зимняя обувь',
    nfcUid: '04:B1:00:01',
    anchorId: first.id,
    description: 'Сапоги, ботинки, тёплые кроссовки',
  );
  final summer = store.addBox(
    name: 'Летнее',
    nfcUid: '04:B1:00:02',
    anchorId: first.id,
    description: 'Сандалии и лёгкие кеды',
  );
  final sport = store.addBox(
    name: 'Спорт',
    nfcUid: '04:B1:00:03',
    anchorId: second.id,
  );
  final kids = store.addBox(
    name: 'Детское',
    nfcUid: '04:B1:00:04',
    anchorId: second.id,
  );
  final repair = store.addBox(
    name: 'На ремонт',
    nfcUid: '04:B1:00:05',
    anchorId: third.id,
    description: 'Отдать в мастерскую',
  );
  final noAnchor = store.addBox(
    name: 'Прочее',
    nfcUid: '04:B1:00:06',
    description: 'Коробка без якоря',
  );

  final seasonType = store.addTagType('Сезон');
  final ownerType = store.addTagType('Владелец');
  final stateType = store.addTagType('Состояние');

  final winterTag = store.addTag(tagTypeId: seasonType.id, name: 'Зимняя');
  final summerTag = store.addTag(tagTypeId: seasonType.id, name: 'Летняя');
  final demiTag = store.addTag(tagTypeId: seasonType.id, name: 'Демисезон');
  final sveta = store.addTag(tagTypeId: ownerType.id, name: 'Светина');
  final misha = store.addTag(tagTypeId: ownerType.id, name: 'Мишина');
  final newState = store.addTag(tagTypeId: stateType.id, name: 'Новая');
  final worn = store.addTag(tagTypeId: stateType.id, name: 'Ношеное');

  store.addItem(
    name: 'Сапоги зимние',
    boxId: winter.id,
    description: 'Чёрные, на меху',
    tagIds: <String>[winterTag.id, sveta.id],
  );
  store.addItem(
    name: 'Ботинки на молнии',
    boxId: winter.id,
    tagIds: <String>[winterTag.id, newState.id],
  );
  store.addItem(
    name: 'Кроссовки тёплые',
    boxId: winter.id,
    tagIds: <String>[demiTag.id, misha.id],
  );
  store.addItem(
    name: 'Сандалии на липучках',
    boxId: summer.id,
    tagIds: <String>[summerTag.id, sveta.id],
  );
  store.addItem(
    name: 'Босоножки',
    boxId: summer.id,
    tagIds: <String>[summerTag.id, worn.id],
  );
  store.addItem(
    name: 'Кеды лёгкие',
    boxId: summer.id,
    tagIds: <String>[summerTag.id],
  );
  store.addItem(
    name: 'Кроссовки беговые',
    boxId: sport.id,
    description: 'Для тренажёрного зала',
    tagIds: <String>[misha.id, newState.id],
  );
  store.addItem(
    name: 'Кеды для зала',
    boxId: sport.id,
    tagIds: <String>[misha.id, worn.id],
  );
  store.addItem(
    name: 'Ботинки детские',
    boxId: kids.id,
    tagIds: <String>[demiTag.id, newState.id],
  );
  store.addItem(
    name: 'Сандалии детские',
    boxId: kids.id,
    tagIds: <String>[summerTag.id],
  );
  store.addItem(
    name: 'Туфли на ремонт',
    boxId: repair.id,
    description: 'Заменить набойки',
  );
  store.addItem(
    name: 'Ботинки без коробки',
    description: 'Лежат на верхней полке',
    tagIds: <String>[demiTag.id],
  );
  store.addItem(
    name: 'Кроссовки старые',
    boxId: noAnchor.id,
  );
  store.addItem(
    name: 'Тапочки',
    boxId: noAnchor.id,
  );

  await store.flush();
}
