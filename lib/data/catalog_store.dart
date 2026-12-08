import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'models/box.dart';
import 'models/partition.dart';
import 'models/shoe_pair.dart';

/// Хранилище каталога: перегородки, коробки и пары обуви.
///
/// Держит данные в памяти и умеет сериализовать их в JSON — это основа
/// файла переноса. Заменяется на постоянное хранилище без изменения экранов.
class CatalogStore extends ChangeNotifier {
  CatalogStore({
    List<Partition>? partitions,
    List<Box>? boxes,
    List<ShoePair>? shoes,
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
  }

  /// Восстанавливает каталог из JSON-строки (содержимое `data.json` в архиве).
  factory CatalogStore.fromJsonString(String source) {
    final Map<String, dynamic> json =
        jsonDecode(source) as Map<String, dynamic>;
    return CatalogStore(
      partitions: (json['partitions'] as List<dynamic>)
          .map((dynamic e) => Partition.fromJson(e as Map<String, dynamic>))
          .toList(),
      boxes: (json['boxes'] as List<dynamic>)
          .map((dynamic e) => Box.fromJson(e as Map<String, dynamic>))
          .toList(),
      shoes: (json['shoes'] as List<dynamic>)
          .map((dynamic e) => ShoePair.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final List<Partition> _partitions = <Partition>[];
  final List<Box> _boxes = <Box>[];
  final List<ShoePair> _shoes = <ShoePair>[];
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
  }) {
    _requireBox(boxId);
    final DateTime now = DateTime.now();
    final ShoePair shoe = ShoePair(
      id: _newId('shoe'),
      name: _requireText(name, 'название пары'),
      boxId: boxId,
      photoPath: photoPath,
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
    _shoes[index] = shoe;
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
      'version': 1,
      'partitions': _partitions.map((Partition p) => p.toJson()).toList(),
      'boxes': _boxes.map((Box b) => b.toJson()).toList(),
      'shoes': _shoes.map((ShoePair s) => s.toJson()).toList(),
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
