import 'package:flutter/foundation.dart';

/// Вид тега: категория, которую задаёт пользователь («Сезон», «Владелец»).
///
/// Виды ранжируются: меньшее значение `rank` — выше в интерфейсе.
@immutable
class TagType {
  const TagType({
    required this.id,
    required this.name,
    required this.rank,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Название вида: «Сезон», «Владелец».
  final String name;

  /// Порядок отображения; меньшее значение — выше.
  final int rank;

  final DateTime createdAt;
  final DateTime updatedAt;

  TagType copyWith({String? name, int? rank, DateTime? updatedAt}) {
    return TagType(
      id: id,
      name: name ?? this.name,
      rank: rank ?? this.rank,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'rank': rank,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory TagType.fromJson(Map<String, dynamic> json) {
    return TagType(
      id: json['id'] as String,
      name: json['name'] as String,
      rank: (json['rank'] as int?) ?? 0,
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
