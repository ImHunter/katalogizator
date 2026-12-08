import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import 'catalog_item.dart';
import 'item_editor_page.dart';
import 'items_store.dart';

/// Главный экран: список записей, поиск, добавление и удаление.
class ItemsPage extends StatefulWidget {
  const ItemsPage({super.key});

  @override
  State<ItemsPage> createState() => _ItemsPageState();
}

class _ItemsPageState extends State<ItemsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEditor({CatalogItem? item}) async {
    final ItemsStore store = context.read<ItemsStore>();
    final ItemDraft? draft = await Navigator.of(context).push<ItemDraft>(
      MaterialPageRoute<ItemDraft>(
        builder: (_) => ItemEditorPage(item: item),
      ),
    );
    if (draft == null) {
      return;
    }
    if (item == null) {
      store.add(draft.name, note: draft.note);
    } else {
      store.update(item.id, name: draft.name, note: draft.note);
    }
  }

  Future<bool> _confirmDelete(CatalogItem item) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(l10n.deleteItemTitle),
          content: Text(l10n.deleteItemMessage(item.name)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.delete),
            ),
          ],
        );
      },
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ItemsStore store = context.watch<ItemsStore>();
    final List<CatalogItem> visible = store.search(_query);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.itemsTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (String value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: const OutlineInputBorder(),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
        ),
      ),
      body: _buildBody(l10n, store, visible),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: Text(l10n.addItem),
      ),
    );
  }

  Widget _buildBody(
    AppLocalizations l10n,
    ItemsStore store,
    List<CatalogItem> visible,
  ) {
    if (store.isEmpty) {
      return _EmptyState(
        title: l10n.itemsEmpty,
        subtitle: l10n.itemsEmptyHint,
        icon: Icons.inventory_2_outlined,
      );
    }
    if (visible.isEmpty) {
      return _EmptyState(
        title: l10n.noResults,
        subtitle: l10n.searchHint,
        icon: Icons.search_off,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: visible.length + 1,
      itemBuilder: (BuildContext context, int index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(
              l10n.itemCount(visible.length),
              style: Theme.of(context).textTheme.labelLarge,
            ),
          );
        }
        final CatalogItem item = visible[index - 1];
        return Dismissible(
          key: ValueKey<String>(item.id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) => _confirmDelete(item),
          onDismissed: (_) => store.remove(item.id),
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            color: Theme.of(context).colorScheme.errorContainer,
            child: Icon(
              Icons.delete_outline,
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
          ),
          child: ListTile(
            leading: CircleAvatar(
              child: Text(item.name.characters.first.toUpperCase()),
            ),
            title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: item.note.isEmpty
                ? null
                : Text(item.note, maxLines: 2, overflow: TextOverflow.ellipsis),
            onTap: () => _openEditor(item: item),
          ),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 56, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.outline),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
