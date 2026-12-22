import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/base_screen.dart';
import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/nfc_entity.dart';
import '../../l10n/app_localizations.dart';
import 'entity_icons.dart';

/// Результат выбора в списке NFC-меток.
@immutable
class NfcTagPickResult {
  const NfcTagPickResult.selected(String this.uid) : cleared = false;

  const NfcTagPickResult.cleared() : uid = null, cleared = true;

  /// UID выбранной существующей метки; `null` при выборе «Без метки».
  final String? uid;

  /// Пользователь выбрал «Без метки».
  final bool cleared;
}

/// Выбор сохранённой NFC-метки того же вида или «Без метки».
///
/// Список содержит только метки коробок для коробки и метки якорей для
/// якоря. Внизу всегда есть строка «Без метки».
class NfcTagPickerPage extends StatelessWidget {
  const NfcTagPickerPage({super.key, required this.target});

  /// Сущность, для которой выбирается метка; важен её вид и текущая метка.
  final NfcEntity target;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final List<NfcEntity> tagged =
        <NfcEntity>[
          if (target is Box)
            ...store.boxes.where((Box box) => box.nfcUid != null)
          else
            ...store.anchors.where((Anchor anchor) => anchor.nfcUid != null),
        ]..sort((NfcEntity a, NfcEntity b) {
          final String left = a.displayNameOr(a.nfcUid ?? '').toLowerCase();
          final String right = b.displayNameOr(b.nfcUid ?? '').toLowerCase();
          return left.compareTo(right);
        });

    return BaseScreen(
      nfcActive: false,
      title: Text(l10n.pickTagTitle),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: <Widget>[
          if (tagged.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.nfcTagPickerEmpty, textAlign: TextAlign.center),
            ),
          for (final NfcEntity entity in tagged)
            ListTile(
              key: ValueKey<String>('nfc-tag-option-${entity.id}'),
              leading: Icon(entityKindIcon(entity.kind)),
              title: Text(entity.displayNameOr(entity.nfcUid!)),
              subtitle: Text(entity.nfcUid!),
              trailing: entity.nfcUid == target.nfcUid
                  ? const Icon(Icons.check)
                  : null,
              onTap: () =>
                  Navigator.of(context)
                      .pop(NfcTagPickResult.selected(entity.nfcUid!)),
            ),
          ListTile(
            key: const ValueKey<String>('nfc-tag-clear'),
            leading: const Icon(Icons.link_off),
            title: Text(l10n.nfcTagNone),
            trailing: target.nfcUid == null ? const Icon(Icons.check) : null,
            onTap: () =>
                Navigator.of(context).pop(const NfcTagPickResult.cleared()),
          ),
        ],
      ),
    );
  }
}
