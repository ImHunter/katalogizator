import 'package:flutter/foundation.dart';

/// Тег — значение внутри вида: «Летняя», «Светина».
@immutable
class Tag {
  const Tag({
    required this.id,
    required this.tagTypeId,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Вид тега, к которому относится значение.
  final String tagTypeId;

  /// Значение: «Летняя», «Светина».
  final String name;

  final DateTime createdAt;
  final DateTime updatedAt;

  Tag copyWith({String? name, String? tagTypeId, DateTime? updatedAt}) {
    return Tag(
      id: id,
      tagTypeId: tagTypeId ?? this.tagTypeId,
      name: name ?? this.name,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Tag && other.id == id && other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, updatedAt);
}
