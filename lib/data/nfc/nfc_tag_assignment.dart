import '../catalog_store.dart';
import '../catalog_undo.dart';
import '../models/anchor.dart';
import '../models/box.dart';
import '../models/nfc_entity.dart';

/// Решение о том, как назначить NFC-метку сущности.
sealed class NfcTagDecision {
  const NfcTagDecision();
}

/// Метка свободна — можно ставить без вопросов.
final class NfcTagFree extends NfcTagDecision {
  const NfcTagFree();
}

/// Метка уже стоит у этой же сущности.
final class NfcTagOwn extends NfcTagDecision {
  const NfcTagOwn();
}

/// Метка принадлежит другой сущности того же вида — нужен вопрос о переносе.
final class NfcTagTransferRequired extends NfcTagDecision {
  const NfcTagTransferRequired(this.owner);

  final NfcEntity owner;
}

/// Метка принадлежит сущности другого вида — перенос запрещён.
final class NfcTagWrongKind extends NfcTagDecision {
  const NfcTagWrongKind(this.owner);

  final NfcEntity owner;
}

/// Правила привязки NFC-меток к якорям и коробкам.
class NfcTagAssignmentService {
  const NfcTagAssignmentService(this.store);

  final CatalogStore store;

  /// Определяет, что делать с меткой [uid] для сущности [target].
  NfcTagDecision decide(NfcEntity target, String uid) {
    final NfcEntity? owner = store.nfcOwnerByUid(uid);
    if (owner == null) {
      return const NfcTagFree();
    }
    if (owner.id == target.id) {
      return const NfcTagOwn();
    }
    if (!_sameKind(owner, target)) {
      return NfcTagWrongKind(owner);
    }
    return NfcTagTransferRequired(owner);
  }

  /// Ставит свободную метку.
  CatalogUndo? assignFree(NfcEntity target, String uid) =>
      store.setEntityNfcUid(target.id, uid);

  /// Переносит метку с другой сущности того же вида.
  CatalogUndo? transfer(NfcEntity target, String uid) =>
      store.transferNfcUid(target.id, uid);

  /// Снимает метку с сущности.
  CatalogUndo? remove(NfcEntity target) =>
      store.setEntityNfcUid(target.id, null);

  static bool _sameKind(NfcEntity first, NfcEntity second) =>
      (first is Anchor && second is Anchor) || (first is Box && second is Box);
}
