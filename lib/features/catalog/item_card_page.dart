import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/item.dart';
import '../../l10n/app_localizations.dart';
import 'catalog_view.dart';

/// Карточка вещи. Пока минимальная: название, описание и привязка.
///
/// Новая вещь создаётся в каталоге не сразу: пока название пустое, её нет.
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
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  Item? _item;
  String? _boxId;
  String? _anchorId;

  @override
  void initState() {
    super.initState();
    final String? id = widget.itemId;
    final Item? existing = id == null ? null : _store.itemById(id);
    _item = existing;
    // Новой вещи подставляем коробку из режима виджета, иначе — его якорь:
    // привязка одна, коробка важнее.
    _boxId = existing == null ? widget.preset.boxId : existing.boxId;
    _anchorId = existing == null
        ? (_boxId == null ? widget.preset.anchorId : null)
        : existing.anchorId;
    _name.text = existing?.name ?? '';
    _description.text = existing?.description ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _onNameChanged(String value) {
    final String name = value.trim();
    if (name.isEmpty) {
      return;
    }
    final Item? item = _item;
    if (item == null) {
      _item = _store.addItem(
        name: name,
        boxId: _boxId,
        anchorId: _anchorId,
        description: _description.text.trim(),
      );
    } else if (item.name != name) {
      _store.updateItem(item.copyWith(name: name));
      _item = _store.itemById(item.id);
    }
    setState(() {});
  }

  void _onDescriptionChanged(String value) {
    final Item? item = _item;
    if (item == null) {
      return;
    }
    if (item.description == value.trim()) {
      return;
    }
    _store.updateItem(item.copyWith(description: value.trim()));
    _item = _store.itemById(item.id);
    setState(() {});
  }

  void _delete() {
    final Item? item = _item;
    if (item == null) {
      Navigator.of(context).pop();
      return;
    }
    _store.removeItem(item.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Box? box = _boxId == null ? null : _store.boxById(_boxId!);
    final Anchor? anchor =
        _anchorId == null ? null : _store.anchorById(_anchorId!);

    return Scaffold(
      appBar: AppBar(
        title: Text(_item?.name ?? l10n.itemNewTitle),
        actions: <Widget>[
          if (_item != null)
            IconButton(
              onPressed: _delete,
              tooltip: l10n.delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          TextField(
            controller: _name,
            autofocus: _item == null,
            textInputAction: TextInputAction.next,
            onChanged: _onNameChanged,
            decoration: InputDecoration(
              labelText: l10n.nameLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _description,
            minLines: 2,
            maxLines: 5,
            onChanged: _onDescriptionChanged,
            decoration: InputDecoration(
              labelText: l10n.itemDescriptionLabel,
              hintText: l10n.itemDescriptionHint,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              box != null ? Icons.inventory_2_outlined : Icons.place_outlined,
            ),
            title: Text(
              box != null
                  ? _titleOf(box.name, box.nfcUid)
                  : anchor != null
                      ? _titleOf(anchor.name, anchor.nfcUid)
                      : l10n.itemNoBox,
            ),
            subtitle: box != null
                ? _subtitleOf(box.name, box.nfcUid)
                : anchor != null
                    ? _subtitleOf(anchor.name, anchor.nfcUid)
                    : null,
          ),
        ],
      ),
    );
  }
}

/// Наименование, а если пусто — NFC-код.
String _titleOf(String name, String nfcUid) =>
    name.trim().isEmpty ? nfcUid : name.trim();

/// NFC-код второй строкой, только если показано наименование.
Widget? _subtitleOf(String name, String nfcUid) =>
    name.trim().isEmpty ? null : Text(nfcUid);
