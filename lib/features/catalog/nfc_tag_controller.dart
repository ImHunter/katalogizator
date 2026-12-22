import '../../data/catalog_store.dart';
import '../../data/catalog_undo.dart';
import '../../data/models/entity.dart';
import '../../data/models/nfc_entity.dart';
import '../../data/nfc/nfc_tag_assignment.dart';
import '../../application/scan/scan_controller.dart';
import '../../application/scan/scan_mode.dart';

/// Действия с NFC-меткой сущности без привязки к виджетам.
class NfcTagController {
  NfcTagController({required CatalogStore store, required ScanController scan})
    : _store = store,
      // ignore: prefer_initializing_formals
      _scan = scan,
      _assignments = NfcTagAssignmentService(store);

  final CatalogStore _store;
  final ScanController _scan;
  final NfcTagAssignmentService _assignments;

  /// Сущность, которой можно назначить метку, по её идентификатору.
  NfcEntity? entityById(String id) {
    final Entity? entity = _store.entityById(id);
    return entity is NfcEntity ? entity : null;
  }

  /// Доступно ли сейчас сканирование.
  bool get canScan => _scan.canScan;

  /// Идёт ли для сущности режим установки метки.
  bool isScanning(String entityId) {
    final ScanMode mode = _scan.mode;
    return mode is SetTagScanMode && mode.entityId == entityId;
  }

  /// Запускает установку метки сканированием.
  bool startScan(String entityId) => _scan.startSetTag(entityId);

  /// Выключает текущий режим сканирования.
  void cancelScan() => _scan.stopMode();

  /// Решение о назначении метки [uid] сущности [target].
  NfcTagDecision decide(NfcEntity target, String uid) =>
      _assignments.decide(target, uid);

  /// Ставит свободную метку.
  CatalogUndo? assignFree(NfcEntity target, String uid) =>
      _assignments.assignFree(target, uid);

  /// Переносит метку с другой сущности того же вида.
  CatalogUndo? transfer(NfcEntity target, String uid) =>
      _assignments.transfer(target, uid);

  /// Снимает метку с сущности.
  CatalogUndo? remove(NfcEntity target) => _assignments.remove(target);
}
