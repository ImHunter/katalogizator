import 'package:flutter/foundation.dart';

import 'item_photo.dart';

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

  /// Фотография по умолчанию — первая в массиве; `null`, если фото нет.
  ItemPhoto? get defaultPhoto => photos.isEmpty ? null : photos.first;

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
