import 'package:flutter/foundation.dart';

import '../models/anchor.dart';
import '../models/box.dart';
import '../models/item.dart';
import '../models/item_photo.dart';
import '../models/tag.dart';
import '../models/tag_type.dart';

/// Чинит ссылочную целостность каталога прямо в переданных списках.
///
/// Нужна, когда данные приходят извне: из хранилища или правок руками.
/// Возвращает список исправлений; пустой список — данные корректны.
///
/// Коробка без якоря — допустимое состояние: битый `anchorId` обнуляется,
/// сама коробка остаётся.
List<String> repairCatalogIntegrity({
  required List<Anchor> anchors,
  required List<Box> boxes,
  required List<Item> items,
  required List<TagType> tagTypes,
  required List<Tag> tags,
}) {
  final List<String> issues = <String>[];

  // 1. Заданный NFC-код уникален — и у якорей, и у коробок.
  final Set<String> seenUids = <String>{};
  for (int i = 0; i < anchors.length; i++) {
    final Anchor anchor = anchors[i];
    final String? uid = anchor.nfcUid;
    if (uid == null) {
      continue;
    }
    if (uid.trim().isEmpty || !seenUids.add(uid)) {
      issues.add('У якоря ${anchor.id} снят пустой или повторный NFC-код');
      anchors[i] = anchor.copyWith(clearNfcUid: true);
    }
  }
  for (int i = 0; i < boxes.length; i++) {
    final Box box = boxes[i];
    final String? uid = box.nfcUid;
    if (uid == null) {
      continue;
    }
    if (uid.trim().isEmpty || !seenUids.add(uid)) {
      issues.add('У коробки ${box.id} снят пустой или повторный NFC-код');
      boxes[i] = box.copyWith(clearNfcUid: true);
    }
  }
  final Map<String, Anchor> anchorsById = <String, Anchor>{
    for (final Anchor anchor in anchors) anchor.id: anchor,
  };
  final Set<String> boxIds = boxes.map((Box box) => box.id).toSet();

  // 2. Битый якорь коробки обнуляется: коробка остаётся без якоря.
  for (int i = 0; i < boxes.length; i++) {
    final Box box = boxes[i];
    final String? anchorId = box.anchorId;
    if (anchorId != null && !anchorsById.containsKey(anchorId)) {
      issues.add('У коробки ${box.nfcUid ?? box.id} снят несуществующий якорь');
      boxes[i] = box.copyWith(clearAnchor: true);
    }
  }

  // 3. Соседство: битые ссылки убираем, симметрию восстанавливаем.
  final Map<String, Set<String>> links = <String, Set<String>>{};
  for (int i = 0; i < anchors.length; i++) {
    final Anchor anchor = anchors[i];
    final Set<String> cleaned = <String>{};
    for (final String neighborId in anchor.neighborIds) {
      if (neighborId == anchor.id || !anchorsById.containsKey(neighborId)) {
        issues.add(
          'У якоря ${anchor.nfcUid ?? anchor.id} убрана битая соседняя ссылка',
        );
        continue;
      }
      cleaned.add(neighborId);
    }
    links[anchor.id] = cleaned;
    if (!setEquals(cleaned, anchor.neighborIds.toSet())) {
      anchors[i] = anchor.copyWith(
        neighborIds: List<String>.unmodifiable(cleaned),
      );
    }
  }
  final Map<String, Set<String>> symmetric = <String, Set<String>>{
    for (final MapEntry<String, Set<String>> entry in links.entries)
      entry.key: <String>{...entry.value},
  };
  for (final MapEntry<String, Set<String>> entry in links.entries) {
    for (final String neighborId in entry.value) {
      symmetric[neighborId]?.add(entry.key);
    }
  }
  for (int i = 0; i < anchors.length; i++) {
    final Anchor anchor = anchors[i];
    final Set<String> next = symmetric[anchor.id] ?? <String>{};
    if (!setEquals(next, anchor.neighborIds.toSet())) {
      issues.add(
        'Восстановлена симметрия соседства у ${anchor.nfcUid ?? anchor.id}',
      );
      anchors[i] = anchor.copyWith(
        neighborIds: List<String>.unmodifiable(next),
      );
    }
  }

  // 4. Вещи: коробка и якорь существуют и не заданы одновременно.
  final Set<String> usedPaths = <String>{};
  final Set<String> usedPhotoIds = <String>{};
  final Set<String> tagTypeIds = tagTypes
      .map((TagType type) => type.id)
      .toSet();
  final Map<String, Tag> tagsById = <String, Tag>{
    for (final Tag tag in tags) tag.id: tag,
  };
  for (int i = 0; i < items.length; i++) {
    final Item item = items[i];
    String? boxId = item.boxId;
    String? anchorId = item.anchorId;

    if (boxId != null && !boxIds.contains(boxId)) {
      issues.add('У вещи «${item.name}» снята несуществующая коробка');
      boxId = null;
    }
    if (anchorId != null && !anchorsById.containsKey(anchorId)) {
      issues.add('У вещи «${item.name}» снят несуществующий якорь');
      anchorId = null;
    }
    if (boxId != null && anchorId != null) {
      issues.add('У вещи «${item.name}» снят якорь: вещь лежит в коробке');
      anchorId = null;
    }

    final Set<String> usedTypes = <String>{};
    final List<String> cleanedTags = <String>[];
    for (final String tagId in item.tagIds) {
      final Tag? tag = tagsById[tagId];
      if (tag == null ||
          !tagTypeIds.contains(tag.tagTypeId) ||
          !usedTypes.add(tag.tagTypeId)) {
        issues.add('У вещи «${item.name}» убран некорректный тег');
        continue;
      }
      cleanedTags.add(tagId);
    }

    final List<ItemPhoto> cleanedPhotos = <ItemPhoto>[];
    for (final ItemPhoto photo in item.photos) {
      final String? path = photo.path;
      final bool hasPath = path != null && path.trim().isNotEmpty;
      final bool hasStoredBytes =
          (photo.bytes != null && photo.bytes!.isNotEmpty) || photo.inDatabase;
      if (!hasPath && !hasStoredBytes) {
        issues.add('У вещи «${item.name}» убрано битое фото');
        continue;
      }
      if (hasPath && !usedPaths.add(path)) {
        issues.add('У вещи «${item.name}» убрано фото с повторным путём');
        continue;
      }
      if (!usedPhotoIds.add(photo.id)) {
        issues.add('У вещи «${item.name}» убрано фото с повторным id');
        continue;
      }
      cleanedPhotos.add(photo);
    }

    if (boxId != item.boxId ||
        anchorId != item.anchorId ||
        !listEquals(cleanedTags, item.tagIds) ||
        !listEquals(cleanedPhotos, item.photos)) {
      items[i] = item.copyWith(
        boxId: boxId,
        clearBox: boxId == null,
        anchorId: anchorId,
        clearAnchor: anchorId == null,
        tagIds: List<String>.unmodifiable(cleanedTags),
        photos: List<ItemPhoto>.unmodifiable(cleanedPhotos),
      );
    }
  }

  // 5. Теги: вид существует.
  for (int i = 0; i < tags.length; i++) {
    if (!tagTypeIds.contains(tags[i].tagTypeId)) {
      issues.add('Удалён тег «${tags[i].name}»: вид не найден');
      tags.removeAt(i);
      i--;
    }
  }

  return List<String>.unmodifiable(issues);
}
