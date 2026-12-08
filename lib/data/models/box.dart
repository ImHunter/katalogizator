import 'package:flutter/foundation.dart';

/// Коробка с обувью.
///
/// Обязательно имеет NFC-метку и привязана к ближайшей перегородке.
/// Координат высоты и глубины в модели нет: поиск идёт по меткам.
@immutable
class Box {
  const Box({
    required this.id,
    required this.label,
    required this.partitionId,
    required this.nfcTagId,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
  });

  /// Внутренний идентификатор.
  final String id;

  /// Номер или подпись: «Коробка 12».
  final String label;

  /// Ближайшая перегородка.
  final String partitionId;

  /// UID NFC-метки на коробке. Уникален среди всех объектов.
  final String nfcTagId;

  /// Краткое описание содержимого.
  final String description;

  final DateTime createdAt;
  final DateTime updatedAt;

  Box copyWith({
    String? label,
    String? partitionId,
    String? nfcTagId,
    String? description,
    DateTime? updatedAt,
  }) {
    return Box(
      id: id,
      label: label ?? this.label,
      partitionId: partitionId ?? this.partitionId,
      nfcTagId: nfcTagId ?? this.nfcTagId,
      description: description ?? this.description,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'label': label,
      'partitionId': partitionId,
      'nfcTagId': nfcTagId,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Box.fromJson(Map<String, dynamic> json) {
    return Box(
      id: json['id'] as String,
      label: json['label'] as String,
      partitionId: json['partitionId'] as String,
      nfcTagId: json['nfcTagId'] as String,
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
