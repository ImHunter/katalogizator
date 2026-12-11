import 'package:flutter/foundation.dart';

/// Вид тега каталога: категория, которую задаёт пользователь («Сезон», «Владелец»).
///
/// Порядок видов задаётся порядком в хранилище — перестановкой элементов.
@immutable
class TagType {
  const TagType({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Название вида: «Сезон», «Владелец».
  final String name;

  final DateTime createdAt;
  final DateTime updatedAt;

  TagType copyWith({String? name, DateTime? updatedAt}) {
    return TagType(
      id: id,
      name: name ?? this.name,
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
