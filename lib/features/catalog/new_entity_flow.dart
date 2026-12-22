import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../application/scan/scan_controller.dart';
import '../../l10n/app_localizations.dart';
import 'name_dialog.dart';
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
  final AppLocalizations l10n = AppLocalizations.of(context);
  final String title = switch (kind) {
    EntityKind.item => l10n.itemNewTitle,
    EntityKind.box => l10n.newBoxTitle,
    EntityKind.anchor => l10n.newAnchorTitle,
  };
  final CatalogStore store = context.read<CatalogStore>();
  final bool canChoose =
      allowChooseExisting &&
      (kind == EntityKind.box || kind == EntityKind.anchor) &&
      nfcUid != null;
  final bool hasUntagged = switch (kind) {
    EntityKind.box => store.boxes.any((Box box) => box.nfcUid == null),
    EntityKind.anchor => store.anchors.any(
      (Anchor anchor) => anchor.nfcUid == null,
    ),
    EntityKind.item => false,
  };
  final ScanController scan = context.read<ScanController>();
  scan.pause();
  NameDialogResult? result;
  try {
    result = await showNameDialogResult(
      context,
      title: title,
      label: l10n.nameLabel,
      chooseLabel: canChoose ? l10n.choose : null,
      chooseEnabled: hasUntagged,
    );
    if (result is NameDialogChooseExisting) {
      if (!context.mounted || nfcUid == null) {
        return null;
      }
      return await _chooseExistingEntity(context, store, kind, nfcUid);
    }
  } finally {
    scan.resume();
  }
  if (result is! NameDialogSubmitted || !context.mounted) {
    return null;
  }
  final String name = result.name;
  final String? liveBoxId = boxId != null && store.boxById(boxId) != null
      ? boxId
      : null;
  final String? liveAnchorId =
      anchorId != null && store.anchorById(anchorId) != null ? anchorId : null;
  return switch (kind) {
    EntityKind.item => store.addItem(
      name: name,
      boxId: liveBoxId,
      anchorId: liveBoxId == null ? liveAnchorId : null,
    ),
    EntityKind.box => store.addBox(
      name: name,
      nfcUid: nfcUid,
      anchorId: liveAnchorId,
    ),
    EntityKind.anchor => store.addAnchor(name: name, nfcUid: nfcUid),
  };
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
