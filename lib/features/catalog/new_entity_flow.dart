import 'package:material_ui/material_ui.dart';

import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import 'entity_create_dialog.dart';
import 'picker_page.dart';

/// Спрашивает название и создаёт сущность выбранного вида.
///
/// Пока открыт диалог, сканирование NFC приостановлено. Отмена возвращает
/// `null` и ничего не создаёт. Для коробки и якоря [nfcUid] сохраняется только
/// после подтверждения названия. [anchorId] и [boxId] — предустановка полей
/// новой вещи или якорь новой коробки; ссылки на несуществующие сущности
/// отбрасываются.
///
/// Если [allowChooseExisting] включён и коробка или якорь создаются по
/// отсканированной метке, в диалоге названия есть кнопка «Выбрать»: она
/// открывает выбор сущностей того же вида без метки, и отсканированный код
/// записывается выбранной коробке или якорю без создания новой сущности.
Future<Entity?> createEntityWithDialog(
  BuildContext context, {
  required EntityKind kind,
  String? nfcUid,
  String? anchorId,
  String? boxId,
  bool allowChooseExisting = false,
}) async {
  return createEntityInDialog(
    context,
    kind: kind,
    nfcUid: nfcUid,
    anchorId: anchorId,
    boxId: boxId,
    allowChooseExisting: allowChooseExisting,
    chooseExisting: _chooseExistingEntity,
  );
}

/// Привязывает отсканированный код к выбранной коробке или якорю без метки.
Future<Entity?> _chooseExistingEntity(
  BuildContext context,
  CatalogStore store,
  EntityKind kind,
  String uid,
) async {
  if (kind != EntityKind.box && kind != EntityKind.anchor) {
    return null;
  }
  final Set<String> taggedIds = switch (kind) {
    EntityKind.box =>
      store.boxes
          .where((Box box) => box.nfcUid != null)
          .map((Box box) => box.id)
          .toSet(),
    EntityKind.anchor =>
      store.anchors
          .where((Anchor anchor) => anchor.nfcUid != null)
          .map((Anchor anchor) => anchor.id)
          .toSet(),
    EntityKind.item => const <String>{},
  };
  final Widget picker = switch (kind) {
    EntityKind.box => BoxPickerPage(showClear: false, excludeIds: taggedIds),
    EntityKind.anchor => AnchorPickerPage(
      showClear: false,
      excludeIds: taggedIds,
    ),
    EntityKind.item => const SizedBox.shrink(),
  };
  final PickerResult? picked = await Navigator.of(
    context,
  ).push<PickerResult>(MaterialPageRoute<PickerResult>(builder: (_) => picker));
  if (!context.mounted ||
      picked == null ||
      picked.cleared ||
      picked.id == null) {
    return null;
  }
  if (store.anchorByNfcUid(uid) != null || store.boxByNfcUid(uid) != null) {
    return null;
  }
  if (kind == EntityKind.anchor) {
    final Anchor? anchor = store.anchorById(picked.id!);
    if (anchor == null || anchor.nfcUid != null) {
      return null;
    }
    final Anchor updated = anchor.withNfcUid(uid);
    store.updateAnchor(updated);
    return store.anchorById(updated.id);
  }
  final Box? box = store.boxById(picked.id!);
  if (box == null || box.nfcUid != null) {
    return null;
  }
  final Box updated = box.withNfcUid(uid);
  store.updateBox(updated);
  return store.boxById(updated.id);
}
