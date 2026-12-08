import 'package:flutter/foundation.dart';

/// Вид тега: категория, которую задаёт пользователь («Сезон», «Владелец»).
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

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory TagType.fromJson(Map<String, dynamic> json) {
    return TagType(
      id: json['id'] as String,
      name: json['name'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TagType && other.id == id && other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, updatedAt);
}
