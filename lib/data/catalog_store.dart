import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'models/box.dart';
import 'models/partition.dart';
import 'models/shoe_pair.dart';
import 'models/tag.dart';
import 'models/tag_type.dart';

/// Хранилище каталога: перегородки, коробки, пары обуви, виды тегов и теги.
///
/// Держит данные в памяти и умеет сериализовать их в JSON — это основа
/// файла переноса. Заменяется на постоянное хранилище без изменения экранов.
class CatalogStore extends ChangeNotifier {
  CatalogStore({
    List<Partition>? partitions,
    List<Box>? boxes,
    List<ShoePair>? shoes,
    List<TagType>? tagTypes,
    List<Tag>? tags,
  }) {
    if (partitions != null) {
      _partitions.addAll(partitions);
    }
    if (boxes != null) {
      _boxes.addAll(boxes);
    }
    if (shoes != null) {
      _shoes.addAll(shoes);
    }
    if (tagTypes != null) {
      _tagTypes.addAll(tagTypes);
    }
    if (tags != null) {
      _tags.addAll(tags);
    }
  }

  /// Восстанавливает каталог из JSON-строки (содержимое `data.json` в архиве).
  factory CatalogStore.fromJsonString(String source) {
    final Map<String, dynamic> json =
        jsonDecode(source) as Map<String, dynamic>;
    return CatalogStore(
      partitions: _list(json['partitions'], Partition.fromJson),
      boxes: _list(json['boxes'], Box.fromJson),
      shoes: _list(json['shoes'], ShoePair.fromJson),
      tagTypes: _list(json['tagTypes'], TagType.fromJson),
      tags: _list(json['tags'], Tag.fromJson),
    );
  }

  static List<T> _list<T>(
    Object? raw,
    T Function(Map<String, dynamic>) build,
  ) {
    final List<dynamic> items = (raw as List<dynamic>?) ?? const <dynamic>[];
    return items
        .map((dynamic e) => build(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  final List<Partition> _partitions = <Partition>[];
  final List<Box> _boxes = <Box>[];
  final List<ShoePair> _shoes = <ShoePair>[];
  final List<TagType> _tagTypes = <TagType>[];
  final List<Tag> _tags = <Tag>[];
  int _idCounter = 0;

  /// Перегородки в порядке слева направо.
  List<Partition> get partitions {
    final List<Partition> sorted = List<Partition>.of(_partitions)
      ..sort((Partition a, Partition b) => a.orderIndex.compareTo(b.orderIndex));
    return List<Partition>.unmodifiable(sorted);
  }

  /// Коробки по алфавиту подписи.
  List<Box> get boxes {
    final List<Box> sorted = List<Box>.of(_boxes)
      ..sort((Box a, Box b) => a.label.compareTo(b.label));
    return List<Box>.unmodifiable(sorted);
  }

  /// Все пары по алфавиту.
  List<ShoePair> get shoes {
    final List<ShoePair> sorted = List<ShoePair>.of(_shoes)
      ..sort((ShoePair a, ShoePair b) => a.name.compareTo(b.name));
    return List<ShoePair>.unmodifiable(sorted);
  }

  /// Виды тегов по алфавиту.
  List<TagType> get tagTypes {
    final List<TagType> sorted = List<TagType>.of(_tagTypes)
      ..sort((TagType a, TagType b) => a.name.compareTo(b.name));
    return List<TagType>.unmodifiable(sorted);
  }

  /// Все теги по алфавиту.
  List<Tag> get tags {
    final List<Tag> sorted = List<Tag>.of(_tags)
      ..sort((Tag a, Tag b) => a.name.compareTo(b.name));
    return List<Tag>.unmodifiable(sorted);
  }

  // --- Перегородки ---------------------------------------------------------

  /// Следующий свободный номер порядка — для новой перегородки.
  int get nextPartitionOrderIndex {
    int maxIndex = -1;
    for (final Partition partition in _partitions) {
      if (partition.orderIndex > maxIndex) {
        maxIndex = partition.orderIndex;
      }
    }
    return maxIndex + 1;
  }

  Partition addPartition(
    String label, {
    int? orderIndex,
    String? nfcTagId,
  }) {
    final DateTime now = DateTime.now();
    final Partition partition = Partition(
      id: _newId('partition'),
      label: _requireText(label, 'label перегородки'),
      orderIndex: orderIndex ?? nextPartitionOrderIndex,
      nfcTagId: nfcTagId,
      createdAt: now,
      updatedAt: now,
    );
    if (partition.nfcTagId != null) {
      _claimTagForPartition(partition.nfcTagId!);
    }
    _partitions.add(partition);
    notifyListeners();
    return partition;
  }

  void updatePartition(Partition partition) {
    final int index =
        _partitions.indexWhere((Partition p) => p.id == partition.id);
    if (index == -1) {
      throw StateError('Перегородка ${partition.id} не найдена');
    }
    if (partition.nfcTagId != null) {
      _claimTagForPartition(partition.nfcTagId!, exceptId: partition.id);
    }
    _partitions[index] = partition;
    notifyListeners();
  }

  /// Удаляет перегородку. Нельзя удалить, пока в её отсеках есть коробки.
  void removePartition(String id) {
    if (_boxes.any((Box box) => box.partitionId == id)) {
      throw StateError('В отсеке перегородки есть коробки');
    }
    final int before = _partitions.length;
    _partitions.removeWhere((Partition p) => p.id == id);
    if (_partitions.length != before) {
      notifyListeners();
    }
  }

  Partition? partitionById(String id) {
    for (final Partition partition in _partitions) {
      if (partition.id == id) {
        return partition;
      }
    }
    return null;
  }

  // --- Коробки -------------------------------------------------------------

  Box addBox({
    required String label,
    required String partitionId,
    required String nfcTagId,
    String description = '',
  }) {
    _requirePartition(partitionId);
    final DateTime now = DateTime.now();
    final Box box = Box(
      id: _newId('box'),
      label: _requireText(label, 'подпись коробки'),
      partitionId: partitionId,
      nfcTagId: _requireText(nfcTagId, 'метка коробки'),
      description: description.trim(),
      createdAt: now,
      updatedAt: now,
    );
    // Метка принадлежит одной коробке: конфликт — ошибка, а не тихая потеря.
    _claimTagForBox(box.nfcTagId);
    _boxes.add(box);
    notifyListeners();
    return box;
  }

  void updateBox(Box box) {
    final int index = _boxes.indexWhere((Box b) => b.id == box.id);
    if (index == -1) {
      throw StateError('Коробка ${box.id} не найдена');
    }
    _requirePartition(box.partitionId);
    _claimTagForBox(box.nfcTagId, exceptId: box.id);
    _boxes[index] = box;
    notifyListeners();
  }

  /// Удаляет коробку. Нельзя удалить, пока в ней лежат пары.
  void removeBox(String id) {
    if (_shoes.any((ShoePair shoe) => shoe.boxId == id)) {
      throw StateError('В коробке есть пары обуви');
    }
    final int before = _boxes.length;
    _boxes.removeWhere((Box b) => b.id == id);
    if (_boxes.length != before) {
      notifyListeners();
    }
  }

  Box? boxById(String id) {
    for (final Box box in _boxes) {
      if (box.id == id) {
        return box;
      }
    }
    return null;
  }

  /// Коробки, привязанные к перегородке.
  List<Box> boxesOf(String partitionId) {
    return List<Box>.unmodifiable(
      _boxes.where((Box box) => box.partitionId == partitionId).toList()
        ..sort((Box a, Box b) => a.label.compareTo(b.label)),
    );
  }

  /// Поиск коробки по метке.
  Box? boxByTag(String nfcTagId) {
    for (final Box box in _boxes) {
      if (box.nfcTagId == nfcTagId) {
        return box;
      }
    }
    return null;
  }

  // --- Пары обуви ----------------------------------------------------------

  ShoePair addShoe({
    required String name,
    required String boxId,
    String? photoPath,
    List<String> tagIds = const <String>[],
  }) {
    _requireBox(boxId);
    _requireTags(tagIds);
    final DateTime now = DateTime.now();
    final ShoePair shoe = ShoePair(
      id: _newId('shoe'),
      name: _requireText(name, 'название пары'),
      boxId: boxId,
      photoPath: photoPath,
      tagIds: _normalizeTagIds(tagIds),
      createdAt: now,
      updatedAt: now,
    );
    _shoes.add(shoe);
    notifyListeners();
    return shoe;
  }

  void updateShoe(ShoePair shoe) {
    final int index = _shoes.indexWhere((ShoePair s) => s.id == shoe.id);
    if (index == -1) {
      throw StateError('Пара ${shoe.id} не найдена');
    }
    _requireBox(shoe.boxId);
    _requireTags(shoe.tagIds);
    _shoes[index] = shoe.copyWith(tagIds: _normalizeTagIds(shoe.tagIds));
    notifyListeners();
  }

  /// Перекладывает пару в другую коробку — простая замена, без подтверждений.
  void moveShoe(String shoeId, String boxId) {
    _requireBox(boxId);
    final int index = _shoes.indexWhere((ShoePair s) => s.id == shoeId);
    if (index == -1) {
      throw StateError('Пара $shoeId не найдена');
    }
    _shoes[index] = _shoes[index].copyWith(boxId: boxId);
    notifyListeners();
  }

  void removeShoe(String id) {
    final int before = _shoes.length;
    _shoes.removeWhere((ShoePair s) => s.id == id);
    if (_shoes.length != before) {
      notifyListeners();
    }
  }

  ShoePair? shoeById(String id) {
    for (final ShoePair shoe in _shoes) {
      if (shoe.id == id) {
        return shoe;
      }
    }
    return null;
  }

  /// Пары в коробке.
  List<ShoePair> shoesIn(String boxId) {
    return List<ShoePair>.unmodifiable(
      _shoes.where((ShoePair shoe) => shoe.boxId == boxId).toList()
        ..sort((ShoePair a, ShoePair b) => a.name.compareTo(b.name)),
    );
  }

  int shoeCount(String boxId) => shoesIn(boxId).length;

  /// Поиск пар по названию.
  List<ShoePair> searchShoes(String query) {
    final String normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return shoes;
    }
    return List<ShoePair>.unmodifiable(
      _shoes
          .where((ShoePair shoe) => shoe.name.toLowerCase().contains(normalized))
          .toList()
        ..sort((ShoePair a, ShoePair b) => a.name.compareTo(b.name)),
    );
  }

  // --- Виды тегов и теги ---------------------------------------------------

  TagType addTagType(String name) {
    final String normalized = _requireText(name, 'название вида тегов');
    if (_tagTypes.any((TagType type) => type.name == normalized)) {
      throw StateError('Вид тегов «$normalized» уже существует');
    }
    final DateTime now = DateTime.now();
    final TagType type = TagType(
      id: _newId('tagtype'),
      name: normalized,
      createdAt: now,
      updatedAt: now,
    );
    _tagTypes.add(type);
    notifyListeners();
    return type;
  }

  void updateTagType(TagType type) {
    final int index = _tagTypes.indexWhere((TagType t) => t.id == type.id);
    if (index == -1) {
      throw StateError('Вид тегов ${type.id} не найден');
    }
    final String normalized = _requireText(type.name, 'название вида тегов');
    if (_tagTypes
        .any((TagType t) => t.id != type.id && t.name == normalized)) {
      throw StateError('Вид тегов «$normalized» уже существует');
    }
    _tagTypes[index] = type.copyWith(name: normalized);
    notifyListeners();
  }

  /// Удаляет вид тегов вместе с его значениями; значения снимаются с пар.
  void removeTagType(String id) {
    final Set<String> removedTagIds = _tags
        .where((Tag tag) => tag.tagTypeId == id)
        .map((Tag tag) => tag.id)
        .toSet();
    _tagTypes.removeWhere((TagType type) => type.id == id);
    _tags.removeWhere((Tag tag) => tag.tagTypeId == id);
    _stripTagsFromShoes(removedTagIds);
    notifyListeners();
  }

  TagType? tagTypeById(String id) {
    for (final TagType type in _tagTypes) {
      if (type.id == id) {
        return type;
      }
    }
    return null;
  }

  /// Теги одного вида, по алфавиту.
  List<Tag> tagsOfType(String tagTypeId) {
    return List<Tag>.unmodifiable(
      _tags.where((Tag tag) => tag.tagTypeId == tagTypeId).toList()
        ..sort((Tag a, Tag b) => a.name.compareTo(b.name)),
    );
  }

  Tag addTag({required String tagTypeId, required String name}) {
    _requireTagType(tagTypeId);
    final String normalized = _requireText(name, 'название тега');
    if (_tags.any((Tag tag) =>
        tag.tagTypeId == tagTypeId && tag.name == normalized)) {
      throw StateError('Тег «$normalized» уже есть в этом виде');
    }
    final DateTime now = DateTime.now();
    final Tag tag = Tag(
      id: _newId('tag'),
      tagTypeId: tagTypeId,
      name: normalized,
      createdAt: now,
      updatedAt: now,
    );
    _tags.add(tag);
    notifyListeners();
    return tag;
  }

  void updateTag(Tag tag) {
    final int index = _tags.indexWhere((Tag t) => t.id == tag.id);
    if (index == -1) {
      throw StateError('Тег ${tag.id} не найден');
    }
    _requireTagType(tag.tagTypeId);
    final String normalized = _requireText(tag.name, 'название тега');
    if (_tags.any((Tag t) =>
        t.id != tag.id &&
        t.tagTypeId == tag.tagTypeId &&
        t.name == normalized)) {
      throw StateError('Тег «$normalized» уже есть в этом виде');
    }
    _tags[index] = tag.copyWith(name: normalized);
    notifyListeners();
  }

  /// Удаляет тег и снимает его со всех пар.
  void removeTag(String id) {
    _tags.removeWhere((Tag tag) => tag.id == id);
    _stripTagsFromShoes(<String>{id});
    notifyListeners();
  }

  Tag? tagById(String id) {
    for (final Tag tag in _tags) {
      if (tag.id == id) {
        return tag;
      }
    }
    return null;
  }

  /// Полностью заменяет набор тегов у пары.
  void setShoeTags(String shoeId, List<String> tagIds) {
    final int index = _shoes.indexWhere((ShoePair s) => s.id == shoeId);
    if (index == -1) {
      throw StateError('Пара $shoeId не найдена');
    }
    _requireTags(tagIds);
    _shoes[index] = _shoes[index].copyWith(tagIds: _normalizeTagIds(tagIds));
    notifyListeners();
  }

  /// Теги пары в порядке «вид → значение».
  List<Tag> tagsOfShoe(String shoeId) {
    final ShoePair? shoe = shoeById(shoeId);
    if (shoe == null) {
      return const <Tag>[];
    }
    final List<Tag> result = <Tag>[];
    for (final String tagId in shoe.tagIds) {
      final Tag? tag = tagById(tagId);
      if (tag != null) {
        result.add(tag);
      }
    }
    return List<Tag>.unmodifiable(result);
  }

  /// Пары, у которых есть указанный тег.
  List<ShoePair> shoesWithTag(String tagId) {
    return List<ShoePair>.unmodifiable(
      _shoes.where((ShoePair shoe) => shoe.tagIds.contains(tagId)).toList()
        ..sort((ShoePair a, ShoePair b) => a.name.compareTo(b.name)),
    );
  }

  /// Пары, у которых есть хотя бы один из указанных тегов.
  List<ShoePair> shoesWithAnyTag(Iterable<String> tagIds) {
    final Set<String> wanted = tagIds.toSet();
    if (wanted.isEmpty) {
      return shoes;
    }
    return List<ShoePair>.unmodifiable(
      _shoes
          .where((ShoePair shoe) => shoe.tagIds.any(wanted.contains))
          .toList()
        ..sort((ShoePair a, ShoePair b) => a.name.compareTo(b.name)),
    );
  }

  // --- Метки ---------------------------------------------------------------

  /// Находит объект по метке: коробку или перегородку.
  Object? findByTag(String nfcTagId) {
    return boxByTag(nfcTagId) ?? partitionByTag(nfcTagId);
  }

  Partition? partitionByTag(String nfcTagId) {
    for (final Partition partition in _partitions) {
      if (partition.nfcTagId == nfcTagId) {
        return partition;
      }
    }
    return null;
  }

  // --- Сериализация --------------------------------------------------------

  /// Содержимое `data.json` файла каталога.
  String toJsonString() {
    return jsonEncode(<String, dynamic>{
      'version': 2,
      'partitions': _partitions.map((Partition p) => p.toJson()).toList(),
      'boxes': _boxes.map((Box b) => b.toJson()).toList(),
      'shoes': _shoes.map((ShoePair s) => s.toJson()).toList(),
      'tagTypes': _tagTypes.map((TagType t) => t.toJson()).toList(),
      'tags': _tags.map((Tag t) => t.toJson()).toList(),
    });
  }

  /// Полная замена содержимого — так работает импорт.
  void replaceWith(CatalogStore other) {
    _partitions
      ..clear()
      ..addAll(other._partitions);
    _boxes
      ..clear()
      ..addAll(other._boxes);
    _shoes
      ..clear()
      ..addAll(other._shoes);
    _tagTypes
      ..clear()
      ..addAll(other._tagTypes);
    _tags
      ..clear()
      ..addAll(other._tags);
    notifyListeners();
  }

  // --- Внутреннее ----------------------------------------------------------

  void _requirePartition(String partitionId) {
    if (partitionById(partitionId) == null) {
      throw StateError('Перегородка $partitionId не найдена');
    }
  }

  void _requireBox(String boxId) {
    if (boxById(boxId) == null) {
      throw StateError('Коробка $boxId не найдена');
    }
  }

  void _requireTagType(String tagTypeId) {
    if (tagTypeById(tagTypeId) == null) {
      throw StateError('Вид тегов $tagTypeId не найден');
    }
  }

  void _requireTags(List<String> tagIds) {
    // Один вид — максимум один тег: «Летняя» и «Зимняя» одновременно нельзя.
    final Set<String> usedTypes = <String>{};
    for (final String tagId in tagIds) {
      final Tag? tag = tagById(tagId);
      if (tag == null) {
        throw StateError('Тег $tagId не найден');
      }
      if (!usedTypes.add(tag.tagTypeId)) {
        final String typeName = tagTypeById(tag.tagTypeId)?.name ?? 'вид';
        throw StateError('У пары может быть только один тег вида «$typeName»');
      }
    }
  }

  List<String> _normalizeTagIds(List<String> tagIds) {
    final List<String> result = <String>[];
    for (final String tagId in tagIds) {
      if (!result.contains(tagId)) {
        result.add(tagId);
      }
    }
    return List<String>.unmodifiable(result);
  }

  void _stripTagsFromShoes(Set<String> tagIds) {
    if (tagIds.isEmpty) {
      return;
    }
    for (int i = 0; i < _shoes.length; i++) {
      final ShoePair shoe = _shoes[i];
      if (shoe.tagIds.any(tagIds.contains)) {
        _shoes[i] = shoe.copyWith(
          tagIds: shoe.tagIds
              .where((String id) => !tagIds.contains(id))
              .toList(growable: false),
        );
      }
    }
  }

  String _requireText(String value, String field) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(value, field, 'не может быть пустым');
    }
    return trimmed;
  }

  /// Забирает метку под коробку. Конфликт двух коробок — ошибка: молча
  /// удалять коробку нельзя, у неё могут быть пары.
  void _claimTagForBox(String nfcTagId, {String? exceptId}) {
    final Box? owner = boxByTag(nfcTagId);
    if (owner != null && owner.id != exceptId) {
      throw StateError('Метка уже привязана к коробке «${owner.label}»');
    }
    for (int i = 0; i < _partitions.length; i++) {
      final Partition partition = _partitions[i];
      if (partition.nfcTagId == nfcTagId) {
        _partitions[i] = partition.copyWith(clearNfcTag: true);
      }
    }
  }

  /// Забирает метку под перегородку. Метка коробки перегородке не отдаётся.
  void _claimTagForPartition(String nfcTagId, {String? exceptId}) {
    if (boxByTag(nfcTagId) != null) {
      throw StateError('Метка уже привязана к коробке');
    }
    for (int i = 0; i < _partitions.length; i++) {
      final Partition partition = _partitions[i];
      if (partition.nfcTagId == nfcTagId && partition.id != exceptId) {
        _partitions[i] = partition.copyWith(clearNfcTag: true);
      }
    }
  }

  String _newId(String prefix) {
    _idCounter += 1;
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}-$_idCounter';
  }
}
