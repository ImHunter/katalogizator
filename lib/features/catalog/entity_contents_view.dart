import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/entity.dart';
import '../../data/models/item.dart';
import '../../l10n/app_localizations.dart';
import 'catalog_filter_widgets.dart';
import 'entity_contents_data.dart';
import 'entity_icons.dart';
import 'item_pictogram.dart';

/// Содержимое коробки или якоря: чипсы тегов и плоский список вещей.
///
/// Виджет не создаёт `Scaffold` и не знает про навигацию: экран задаёт шапку,
/// а тап по вещи передаёт через [onItemTap].
class EntityContentsView extends StatefulWidget {
  const EntityContentsView({
    super.key,
    required this.entity,
    required this.onItemTap,
  });

  /// Коробка или якорь, чьи вещи показываются.
  final Entity entity;

  final ValueChanged<Item> onItemTap;

  @override
  State<EntityContentsView> createState() => _EntityContentsViewState();
}

class _EntityContentsViewState extends State<EntityContentsView> {
  final Set<String> _selectedTagIds = <String>{};

  void _toggleTag(String tagId) {
    setState(() {
      if (!_selectedTagIds.remove(tagId)) {
        _selectedTagIds.add(tagId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final List<EntityContentsEntry> all = entityContentsEntries(
      store,
      widget.entity,
    );
    final bool filtered = _selectedTagIds.isNotEmpty;
    final List<EntityContentsEntry> visible = filtered
        ? all
              .where(
                (EntityContentsEntry entry) =>
                    entry.item.tagIds.any(_selectedTagIds.contains),
              )
              .toList(growable: false)
        : all;

    final Widget body;
    if (all.isEmpty) {
      body = _ContentsEmpty(
        text: widget.entity is Anchor
            ? l10n.contentsEmptyAnchor
            : l10n.contentsEmptyBox,
      );
    } else if (visible.isEmpty) {
      body = _ContentsEmpty(text: l10n.contentsEmptyFilter);
    } else {
      body = ListView.builder(
        key: const ValueKey<String>('contents-list'),
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: visible.length,
        itemBuilder: (BuildContext context, int index) {
          final EntityContentsEntry entry = visible[index];
          return _ContentsItemTile(
            entry: entry,
            onTap: () => widget.onItemTap(entry.item),
          );
        },
      );
    }

    return Column(
      children: <Widget>[
        CatalogTagFilter(
          store: store,
          selected: _selectedTagIds,
          onToggle: _toggleTag,
        ),
        Expanded(child: body),
      ],
    );
  }
}

class _ContentsEmpty extends StatelessWidget {
  const _ContentsEmpty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          text,
          key: const ValueKey<String>('contents-empty'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}

class _ContentsItemTile extends StatelessWidget {
  const _ContentsItemTile({required this.entry, required this.onTap});

  final EntityContentsEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color subdued = theme.colorScheme.onSurfaceVariant;
    final String description = entry.item.description.trim();
    return ListTile(
      key: ValueKey<String>('contents-item-${entry.item.id}'),
      leading: ItemPictogram(item: entry.item),
      minLeadingWidth: 24,
      horizontalTitleGap: 8,
      title: Text(entry.item.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (description.isNotEmpty) ...<Widget>[
            Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 2),
          ],
          Row(
            children: <Widget>[
              EntityKindIcon(entry.container.kind, size: 16, color: subdued),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  entry.container.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: subdued),
                ),
              ),
            ],
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}
