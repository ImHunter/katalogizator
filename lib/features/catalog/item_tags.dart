import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/tag_colors.dart';
import '../../data/catalog_store.dart';
import '../../data/models/item.dart';
import '../../data/models/tag.dart';
import '../../data/models/tag_type.dart';
import '../../l10n/app_localizations.dart';
import 'tags_page.dart';

/// Блок тегов в карточке вещи: чипсы и кнопка выбора.
///
/// Если в системе нет ни одного значения тега, вся область открывает экран
/// работы с тегами (FR-171).
class ItemTags extends StatelessWidget {
  const ItemTags({super.key, required this.item});

  final Item item;

  Widget _tagChip(CatalogStore store, Tag tag) {
    final int color = store.colorOfTag(tag);
    return Chip(
      label: Text(tag.name),
      backgroundColor: tagColorBackground(color),
      labelStyle: TextStyle(color: tagColorForeground(color)),
      side: BorderSide.none,
    );
  }

  Future<void> _edit(BuildContext context) async {
    if (context.read<CatalogStore>().tags.isEmpty) {
      await Navigator.of(
        context,
      ).push<void>(MaterialPageRoute<void>(builder: (_) => const TagsPage()));
      return;
    }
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
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final List<Tag> tags = store.tagsOfItem(item.id);
    final bool noTags = store.tags.isEmpty;

    return InkWell(
      key: const ValueKey<String>('item-tags-area'),
      onTap: noTags ? () => _edit(context) : null,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                l10n.tagsSection,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _edit(context),
                child: Text(l10n.editTags),
              ),
            ],
          ),
          if (tags.isEmpty)
            Text(l10n.noTags)
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final Tag tag in tags) _tagChip(store, tag),
              ],
            ),
        ],
      ),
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
    final List<TagType> types = _store.tagTypes;
    final bool hasTags = types.any(
      (TagType type) => _store.tagsOfType(type.id).isNotEmpty,
    );

    return AlertDialog(
      title: Text(l10n.editTags),
      content: SizedBox(
        width: double.maxFinite,
        child: !hasTags
            ? Text(types.isEmpty ? l10n.tagsEmpty : l10n.noTags)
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
          onPressed: hasTags
              ? () => Navigator.pop(context, _selected.toList())
              : null,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
