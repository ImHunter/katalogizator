import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_store.dart';
import '../../data/models/tag.dart';
import '../../data/models/tag_type.dart';
import '../../l10n/app_localizations.dart';

/// Экран тегов: виды и значения, добавление и удаление.
class TagsPage extends StatelessWidget {
  const TagsPage({super.key});

  Future<String?> _askName(BuildContext context, String title) {
    return showDialog<String>(
      context: context,
      builder: (BuildContext context) => _NameDialog(title: title),
    );
  }

  Future<void> _addType(BuildContext context, CatalogStore store) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? name = await _askName(context, l10n.addTagType);
    if (name == null || name.trim().isEmpty) {
      return;
    }
    store.addTagType(name.trim());
  }

  Future<void> _addTag(
    BuildContext context,
    CatalogStore store,
    TagType type,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? name = await _askName(context, l10n.addTag);
    if (name == null || name.trim().isEmpty) {
      return;
    }
    store.addTag(tagTypeId: type.id, name: name.trim());
  }

  Future<void> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required VoidCallback action,
  }) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      action();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final List<TagType> types = store.tagTypes;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tagsTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.addTagType,
            onPressed: () => _addType(context, store),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: types.isEmpty
          ? Center(child: Text(l10n.tagsEmpty))
          : ListView(
              children: <Widget>[
                for (final TagType type in types) ...<Widget>[
                  ListTile(
                    title: Text(type.name),
                    subtitle: Text('${store.tagsOfType(type.id).length}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        IconButton(
                          tooltip: l10n.addTag,
                          onPressed: () => _addTag(context, store, type),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                        IconButton(
                          tooltip: l10n.delete,
                          onPressed: () => _confirm(
                            context,
                            title: l10n.deleteTagTypeTitle,
                            message: l10n.deleteTagTypeMessage,
                            action: () => store.removeTagType(type.id),
                          ),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ),
                  for (final Tag tag in store.tagsOfType(type.id))
                    ListTile(
                      contentPadding: const EdgeInsets.only(left: 32, right: 16),
                      dense: true,
                      title: Text(tag.name),
                      trailing: IconButton(
                        onPressed: () => _confirm(
                          context,
                          title: l10n.deleteTagTitle,
                          message: l10n.deleteTagMessage,
                          action: () => store.removeTag(tag.id),
                        ),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  const Divider(height: 1),
                ],
              ],
            ),
    );
  }
}

/// Диалог ввода названия. Контроллер живёт в состоянии диалога.
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title});

  final String title;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(border: OutlineInputBorder()),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
