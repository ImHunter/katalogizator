import 'package:flutter_test/flutter_test.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/data/photo_file_name.dart';

void main() {
  test('имя файла содержит вид, id сущности, название и id фото', () {
    expect(
      photoFileName(
        kind: EntityKind.item,
        entityId: 'item-1',
        entityName: 'Кроссовки белые',
        photoId: 'photo-2',
      ),
      'item_item-1_Кроссовки_белые_photo-2.webp',
    );
  });

  test('пустое название опускается', () {
    expect(
      photoFileName(
        kind: EntityKind.box,
        entityId: 'box-1',
        entityName: '   ',
        photoId: 'photo-2',
      ),
      'box_box-1_photo-2.webp',
    );
  });

  test('запрещённые символы и пробелы заменяются, подчёркивания схлопываются',
      () {
    expect(
      photoFileName(
        kind: EntityKind.anchor,
        entityId: 'anchor-1',
        entityName: '  Полка/1:  "верх"  ',
        photoId: 'photo-2',
      ),
      'anchor_anchor-1_Полка_1_верх_photo-2.webp',
    );
  });

  test('название обрезается до лимита', () {
    final String longName = 'я' * 60;
    expect(
      photoFileName(
        kind: EntityKind.item,
        entityId: 'i',
        entityName: longName,
        photoId: 'p',
      ),
      'item_i_${'я' * kPhotoFileNameNameLimit}_p.webp',
    );
  });

  test('одинаковые названия разных сущностей дают разные имена', () {
    final String first = photoFileName(
      kind: EntityKind.box,
      entityId: 'box-1',
      entityName: 'Одинаковая',
      photoId: 'photo-1',
    );
    final String second = photoFileName(
      kind: EntityKind.box,
      entityId: 'box-2',
      entityName: 'Одинаковая',
      photoId: 'photo-1',
    );
    expect(first, isNot(second));
  });
}
