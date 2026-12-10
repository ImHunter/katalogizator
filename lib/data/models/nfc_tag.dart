import 'package:flutter/foundation.dart';

/// Назначение NFC-метки.
enum NfcTagKind {
  /// Географическая точка: задаёт район, имеет соседей.
  geo,

  /// Метка, наклеенная на коробку.
  box,
}

/// NFC-метка из общего реестра.
///
/// Географическая метка и метка коробки — это одна и та же сущность,
/// различаются признаком [kind]. Связь с районом живёт на метке коробки:
/// поле [geoTagId].
@immutable
class NfcTag {
  const NfcTag({
    required this.id,
    required this.uid,
    required this.kind,
    required this.createdAt,
    required this.updatedAt,
    this.geoTagId,
    this.neighborIds = const <String>[],
  });

  final String id;

  /// UID физической метки. Уникален во всём реестре.
  final String uid;

  /// Признак: географическая точка или метка коробки.
  final NfcTagKind kind;

  /// Для метки коробки — к какой географической точке она относится.
  final String? geoTagId;

  /// Для географической точки — соседние точки. Связь симметрична.
  final List<String> neighborIds;

  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isGeo => kind == NfcTagKind.geo;

  NfcTag copyWith({
    String? uid,
    String? geoTagId,
    bool clearGeoTag = false,
    List<String>? neighborIds,
    DateTime? updatedAt,
  }) {
    return NfcTag(
      id: id,
      uid: uid ?? this.uid,
      kind: kind,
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
