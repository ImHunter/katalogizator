import 'package:material_ui/material_ui.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';
import 'package:katalogizator/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../l10n/proto_localizations.dart';

/// Блок тегов в карточке вещи: чипсы и кнопка выбора.
class ItemTags extends StatelessWidget {
  const ItemTags({super.key, required this.item});

  final Item item;

  Future<void> _edit(BuildContext context) async {
    final List<String>? selected = await showDialog<List<String>>(
      context: context,
      builder: (BuildContext context) => _TagSelector(item: item),
    );
    if (selected == null || !context.mounted) {
      return;
    }
    context.read<CatalogStore>().setItemTags(item.id, selected);
  }

  @override
  Widget build(BuildContext context) {
    final ProtoLocalizations proto = ProtoLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final List<Tag> tags = store.tagsOfItem(item.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              proto.tagsSection,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const Spacer(),
            TextButton(
              onPressed: () => _edit(context),
              child: Text(proto.editTags),
            ),
          ],
        ),
        if (tags.isEmpty)
          Text(proto.noTags)
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final Tag tag in tags) Chip(label: Text(tag.name)),
            ],
          ),
      ],
    );
  }
}

/// Диалог выбора тегов. В каждом виде можно выбрать только один тег.
class _TagSelector extends StatefulWidget {
  const _TagSelector({required this.item});

  final Item item;

  @override
  State<_TagSelector> createState() => _TagSelectorState();
}

class _TagSelectorState extends State<_TagSelector> {
  late final CatalogStore _store = context.read<CatalogStore>();
  late final Set<String> _selected = widget.item.tagIds.toSet();

  void _toggle(Tag tag) {
    setState(() {
      if (_selected.contains(tag.id)) {
        _selected.remove(tag.id);
        return;
      }
      // Один тег на вид: снимаем другие теги того же вида.
      final Tag? same = _store.catalogTagById(tag.id);
      if (same != null) {
        for (final String id in _selected.toList()) {
          final Tag? other = _store.catalogTagById(id);
          if (other?.tagTypeId == same.tagTypeId) {
            _selected.remove(id);
          }
        }
      }
      _selected.add(tag.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ProtoLocalizations proto = ProtoLocalizations.of(context);
    final List<TagType> types = _store.tagTypes;

    return AlertDialog(
      title: Text(proto.editTags),
      content: SizedBox(
        width: double.maxFinite,
        child: types.isEmpty
            ? Text(proto.tagsEmpty)
            : ListView(
                shrinkWrap: true,
                children: <Widget>[
                  for (final TagType type in types) ...<Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        type.name,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    for (final Tag tag in _store.tagsOfType(type.id))
                      CheckboxListTile(
                        value: _selected.contains(tag.id),
                        title: Text(tag.name),
                        onChanged: (_) => _toggle(tag),
                      ),
                  ],
                ],
              ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _selected.toList()),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
