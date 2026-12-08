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

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'tagTypeId': tagTypeId,
      'name': name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Tag.fromJson(Map<String, dynamic> json) {
    return Tag(
      id: json['id'] as String,
      tagTypeId: json['tagTypeId'] as String,
      name: json['name'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Tag && other.id == id && other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, updatedAt);
}
