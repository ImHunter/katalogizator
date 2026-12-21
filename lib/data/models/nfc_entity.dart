import 'entity.dart';
import 'item_photo.dart';

/// Сущность, которой можно назначить NFC-метку: якорь или коробка.
///
/// Код метки необязателен: `null` означает, что метка не привязана.
/// Уникальность кода среди всех якорей и коробок держит `CatalogStore`.
abstract class NfcEntity extends Entity {
  const NfcEntity({
    required super.id,
    required super.name,
    required super.createdAt,
    required super.updatedAt,
    required this.nfcUid,
    super.description = '',
    super.photos = const <ItemPhoto>[],
  });

  /// UID физической метки; `null` — метка не привязана.
  final String? nfcUid;

  /// Возвращает копию с другим кодом метки; `null` снимает метку.
  NfcEntity withNfcUid(String? nfcUid);
}
