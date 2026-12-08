import 'package:flutter/foundation.dart';

/// Перегородка верхнего этажа шкафа.
///
/// Опорная точка: по её порядковому номеру приложение понимает, в каком месте
/// шкафа находится пользователь.
@immutable
class Partition {
  const Partition({
    required this.id,
    required this.label,
    required this.orderIndex,
    required this.createdAt,
    required this.updatedAt,
    this.nfcTagId,
  });

  /// Внутренний идентификатор.
  final String id;

  /// Номер или подпись: «Перегородка 1».
  final String label;

  /// Порядок слева направо, начиная с нуля.
  final int orderIndex;

  /// UID NFC-метки, если она уже наклеена и считана.
  final String? nfcTagId;

  final DateTime createdAt;
  final DateTime updatedAt;

  Partition copyWith({
    String? label,
    int? orderIndex,
    String? nfcTagId,
    bool clearNfcTag = false,
    DateTime? updatedAt,
  }) {
    return Partition(
      id: id,
      label: label ?? this.label,
      orderIndex: orderIndex ?? this.orderIndex,
      nfcTagId: clearNfcTag ? null : (nfcTagId ?? this.nfcTagId),
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'label': label,
      'orderIndex': orderIndex,
      'nfcTagId': nfcTagId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Partition.fromJson(Map<String, dynamic> json) {
    return Partition(
      id: json['id'] as String,
      label: json['label'] as String,
      orderIndex: json['orderIndex'] as int,
      nfcTagId: json['nfcTagId'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Partition && other.id == id && other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, updatedAt);
}
