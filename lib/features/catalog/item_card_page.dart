import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/item.dart';
import '../../l10n/app_localizations.dart';
import 'catalog_view.dart';
import 'entity_card.dart';

/// Карточка вещи: базовая карточка сущности плюс привязка и удаление.
///
/// Новая вещь создаётся в каталоге не сразу: пока наименование пустое, её нет.
class ItemCardPage extends StatefulWidget {
  const ItemCardPage({
    super.key,
    this.itemId,
    this.preset = const CatalogPreset(),
  });

  final String? itemId;
  final CatalogPreset preset;

  @override
  State<ItemCardPage> createState() => _ItemCardPageState();
}

class _ItemCardPageState extends State<ItemCardPage> {
  late final CatalogStore _store = context.read<CatalogStore>();
  final TextEditingController _draftName = TextEditingController();
  String? _id;

  @override
  void initState() {
    super.initState();
    _id = widget.itemId;
    final Item? existing = _id == null ? null : _store.itemById(_id!);
    _draftName.text = existing?.name ?? '';
  }

  @override
  void dispose() {
    _draftName.dispose();
    super.dispose();
  }

  void _createOnFirstLetter(String value) {
    if (_id != null) {
      return;
    }
    final String name = value.trim();
    if (name.isEmpty) {
      return;
    }
    final Item item = _store.addItem(
      name: name,
      boxId: widget.preset.boxId,
      anchorId: widget.preset.anchorId,
    );
    setState(() => _id = item.id);
  }

  void _delete(Item item) {
    _store.removeItem(item.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final Item? item = _id == null ? null : store.itemById(_id!);

    return Scaffold(
      appBar: AppBar(
        title: Text(item?.name ?? l10n.itemNewTitle),
        actions: <Widget>[
          if (item != null)
            IconButton(
              onPressed: () => _delete(item),
              tooltip: l10n.delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: item == null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                TextField(
                  controller: _draftName,
                  autofocus: true,
                  onChanged: _createOnFirstLetter,
                  decoration: InputDecoration(
                    labelText: l10n.nameLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                EntityCard(
                  entityId: item.id,
                  footer: _BindingTile(item: item, store: store),
                ),
              ],
            ),
    );
  }
}

/// Показывает, куда привязана вещь: коробка, якорь или ничего.
class _BindingTile extends StatelessWidget {
  const _BindingTile({required this.item, required this.store});

  final Item item;
  final CatalogStore store;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Box? box = item.boxId == null ? null : store.boxById(item.boxId!);
    final Anchor? anchor =
        item.anchorId == null ? null : store.anchorById(item.anchorId!);

    final String title;
    final String? subtitle;
    final IconData icon;
    if (box != null) {
      title = box.name;
      subtitle = box.nfcUid;
      icon = Icons.inventory_2_outlined;
    } else if (anchor != null) {
      title = anchor.name;
      subtitle = anchor.nfcUid;
      icon = Icons.anchor_outlined;
    } else {
      title = l10n.itemNoBox;
      subtitle = null;
      icon = Icons.link_off;
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
    );
  }
}
