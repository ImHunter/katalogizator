import 'package:flutter/foundation.dart';

import 'item_photo.dart';

/// Вид сущности. По нему строятся меню и подписи: коробка и якорь умеют
/// открывать собственный каталог, вещь — нет.
enum EntityKind { item, box, anchor }

/// Сущность — общая база каталога: идентификатор, наименование, описание,
/// фотографии и даты.
///
/// От неё наследуются якорь, коробка и вещь. Отдельной таблицы у базы нет:
/// это общие поля трёх типов. Фотографии есть у всех трёх, теги — только у вещи.
@immutable
abstract class Entity {
  const Entity({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
    this.photos = const <ItemPhoto>[],
  });

  /// Внутренний идентификатор.
  final String id;

  /// Наименование: «Кроссовки белые», «Коробка 12», «Левый отсек».
  final String name;

  /// Опциональное описание.
  final String description;

  /// Фотографии по порядку. Первая — основная.
  final List<ItemPhoto> photos;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// Вид сущности: вещь, коробка или якорь.
  EntityKind get kind;

  /// Теги сущности. `null` — теги у этого вида невозможны.
  ///
  /// В базовом классе тегов нет; вещь переопределяет поле коллекцией.
  List<String>? get tagIds => null;

  /// Можно ли вешать теги: у коробки и якоря — нет, у вещи — да.
  bool get hasTags => tagIds != null;

  /// Можно ли сделать сущность коробкой. Только якорь умеет превращаться.
  bool get canBecomeBox => false;

  /// Можно ли сделать сущность якорем. Только коробка умеет превращаться.
  bool get canBecomeAnchor => false;

  /// Есть ли у сущности соседи. Только у якоря.
  bool get canHaveNeighbors => false;

  /// Доступен ли каталог этой сущности.
  ///
  /// В базе — `false`: у вещи своего каталога нет. Коробка и якорь
  /// переопределяют на `true`. Построитель карточки по этому признаку
  /// добавляет закладку или кнопку «Каталог».
  bool get hasCatalog => false;

  /// Фотография по умолчанию — первая в массиве; `null`, если фото нет.
  ItemPhoto? get defaultPhoto => photos.isEmpty ? null : photos.first;

  /// Название для показа; если оно пустое, возвращает [fallback].
  String displayNameOr(String fallback) {
    final String trimmed = name.trim();
    return trimmed.isNotEmpty ? trimmed : fallback;
  }

  /// Возвращает копию сущности с другим набором фотографий.
  ///
  /// Нужно хранилищу: фото есть у всех трёх типов, а списки у каждого свои.
  Entity withPhotos(List<ItemPhoto> photos);

  /// Возвращает копию с другими наименованием и описанием.
  Entity withText({String? name, String? description});

  /// Сущности равны, если совпали идентификатор и дата изменения.
  @override
  bool operator ==(Object other) =>
      other is Entity &&
      other.runtimeType == runtimeType &&
      other.id == id &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, updatedAt);
}
