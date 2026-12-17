import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_store.dart';
import '../../data/models/entity.dart';
import '../../data/nfc/scan_controller.dart';
import '../../l10n/app_localizations.dart';
import 'name_dialog.dart';

/// Спрашивает название и создаёт сущность выбранного вида.
///
/// Пока открыт диалог, сканирование NFC приостановлено. Отмена возвращает
/// `null` и ничего не создаёт. Для коробки и якоря [nfcUid] сохраняется только
/// после подтверждения названия. [anchorId] и [boxId] — предустановка полей
/// новой вещи или якорь новой коробки; ссылки на несуществующие сущности
/// отбрасываются.
Future<Entity?> createEntityWithDialog(
  BuildContext context, {
  required EntityKind kind,
  String? nfcUid,
  String? anchorId,
  String? boxId,
}) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final String title = switch (kind) {
    EntityKind.item => l10n.itemNewTitle,
    EntityKind.box => l10n.newBoxTitle,
    EntityKind.anchor => l10n.newAnchorTitle,
  };
  final ScanController scan = context.read<ScanController>();
  scan.pause();
  final String? name;
  try {
    name = await showNameDialog(context, title: title, label: l10n.nameLabel);
  } finally {
    scan.resume();
  }
  if (name == null || !context.mounted) {
    return null;
  }
  final CatalogStore store = context.read<CatalogStore>();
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
