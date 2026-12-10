import 'package:flutter/foundation.dart';

/// Назначение NFC-метки.
enum NfcTagKind {
  /// Географическая точка: задаёт район, имеет соседей.
  geo,

  /// Метка на коробке. Это и есть коробка: своих отдельных сущностей нет.
  box,
}

/// NFC-метка из общего реестра.
///
/// Географическая точка и коробка — одна сущность, различаются признаком
/// [kind]. У коробки есть подпись и описание, у точки — только соседи.
@immutable
class NfcTag {
  const NfcTag({
    required this.id,
    required this.uid,
    required this.kind,
    required this.createdAt,
    required this.updatedAt,
    this.label = '',
    this.description = '',
    this.geoTagId,
    this.neighborIds = const <String>[],
  });

  final String id;

  /// UID физической метки. Уникален во всём реестре.
  final String uid;

  /// Признак: географическая точка или коробка.
  final NfcTagKind kind;

  /// Подпись коробки: «Коробка 12». У точки всегда пустая.
  final String label;

  /// Описание содержимого коробки. У точки всегда пустое.
  final String description;

  /// Для коробки — к какой географической точке она относится.
  final String? geoTagId;

  /// Для географической точки — соседние точки. Связь симметрична.
  final List<String> neighborIds;

  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isGeo => kind == NfcTagKind.geo;

  bool get isBox => kind == NfcTagKind.box;

  /// Подпись для интерфейса: у коробки — её label, у точки — UID.
  String get displayName => isBox && label.isNotEmpty ? label : uid;

  NfcTag copyWith({
    NfcTagKind? kind,
    String? uid,
    String? label,
    String? description,
    String? geoTagId,
    bool clearGeoTag = false,
    List<String>? neighborIds,
    DateTime? updatedAt,
  }) {
    return NfcTag(
      id: id,
      uid: uid ?? this.uid,
      kind: kind ?? this.kind,
      label: label ?? this.label,
      description: description ?? this.description,
      geoTagId: clearGeoTag ? null : (geoTagId ?? this.geoTagId),
      neighborIds: neighborIds ?? this.neighborIds,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'uid': uid,
      'kind': kind.name,
      'label': label,
      'description': description,
      'geoTagId': geoTagId,
      'neighborIds': neighborIds,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory NfcTag.fromJson(Map<String, dynamic> json) {
    final List<dynamic> raw =
        (json['neighborIds'] as List<dynamic>?) ?? const <dynamic>[];
    return NfcTag(
      id: json['id'] as String,
      uid: json['uid'] as String,
      kind: NfcTagKind.values.firstWhere(
        (NfcTagKind value) => value.name == json['kind'],
        orElse: () => NfcTagKind.box,
      ),
      label: (json['label'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      geoTagId: json['geoTagId'] as String?,
      neighborIds:
          raw.map((dynamic e) => e as String).toList(growable: false),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is NfcTag && other.id == id && other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, updatedAt);
}
