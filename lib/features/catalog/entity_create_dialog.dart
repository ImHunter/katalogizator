import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../application/scan/scan_controller.dart';
import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../l10n/app_localizations.dart';
import 'name_dialog.dart';

/// Создаёт сущность по названию из общего диалога.
///
/// Пока открыт диалог, сканирование NFC приостановлено. Отмена возвращает
/// `null` и ничего не создаёт; для коробки и якоря [nfcUid] сохраняется только
/// после подтверждения названия. [anchorId] и [boxId] — предустановка полей
/// новой вещи или якорь новой коробки; ссылки на несуществующие сущности
/// отбрасываются.
///
/// Если [allowChooseExisting] включён, [chooseExisting] задан и коробка или
/// якорь создаются по отсканированной метке, в диалоге названия есть кнопка
/// «Выбрать»: она передаёт управление [chooseExisting], который привязывает
/// отсканированный код к существующей сущности без создания новой.
Future<Entity?> createEntityInDialog(
  BuildContext context, {
  required EntityKind kind,
  String? nfcUid,
  String? anchorId,
  String? boxId,
  bool allowChooseExisting = false,
  Future<Entity?> Function(
    BuildContext context,
    CatalogStore store,
    EntityKind kind,
    String uid,
  )?
  chooseExisting,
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
      chooseExisting != null &&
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
      if (!context.mounted || nfcUid == null || chooseExisting == null) {
        return null;
      }
      return await chooseExisting(context, store, kind, nfcUid);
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
