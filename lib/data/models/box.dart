import 'package:flutter/foundation.dart';

/// Коробка с вещами.
///
/// Своей NFC-метки может не иметь: при переклейке метка молча переезжает
/// на другую коробку. Связь с районом хранится на метке коробки, а не здесь.
@immutable
class Box {
  const Box({
    required this.id,
    required this.label,
    required this.createdAt,
    required this.updatedAt,
    this.tagId,
    this.description = '',
  });

  /// Внутренний идентификатор.
  final String id;

  /// Номер или подпись: «Коробка 12».
  final String label;

  /// Ссылка на NFC-метку коробки из общего реестра. Может отсутствовать.
  final String? tagId;

  /// Краткое описание содержимого.
  final String description;

  final DateTime createdAt;
  final DateTime updatedAt;

  Box copyWith({
    String? label,
    String? tagId,
    bool clearTag = false,
    String? description,
    DateTime? updatedAt,
  }) {
    return Box(
      id: id,
      label: label ?? this.label,
      tagId: clearTag ? null : (tagId ?? this.tagId),
      description: description ?? this.description,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'label': label,
      'tagId': tagId,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Box.fromJson(Map<String, dynamic> json) {
    return Box(
      id: json['id'] as String,
      label: json['label'] as String,
      tagId: json['tagId'] as String?,
      description: (json['description'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Box && other.id == id && other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, updatedAt);
}
