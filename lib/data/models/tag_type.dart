import 'package:flutter/foundation.dart';

/// Вид тега каталога: категория, которую задаёт пользователь («Сезон», «Владелец»).
///
/// Порядок видов задаётся порядком в хранилище — перестановкой элементов.
@immutable
class TagType {
  const TagType({
    required this.id,
    required this.name,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Название вида: «Сезон», «Владелец».
  final String name;

  /// Цвет вида тегов (ARGB): им окрашиваются теги этого вида.
  final int color;

  final DateTime createdAt;
  final DateTime updatedAt;

  TagType copyWith({String? name, int? color, DateTime? updatedAt}) {
    return TagType(
      id: id,
      name: name ?? this.name,
      color: color ?? this.color,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TagType && other.id == id && other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, updatedAt);
}
