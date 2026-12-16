import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_store.dart';
import '../../core/base_screen.dart';
import '../../core/tag_colors.dart';
import '../../data/models/tag.dart';
import '../../data/models/tag_type.dart';
import '../../l10n/app_localizations.dart';

/// Экран тегов: виды и значения, добавление и удаление.
///
/// Пока он открыт, NFC-сканы на паузе (через [BaseScreen.nfcActive]).
class TagsPage extends StatelessWidget {
  const TagsPage({super.key});

  Future<String?> _askName(
    BuildContext context,
    String title, {
    String? initial,
  }) {
    return showDialog<String>(
      context: context,
      builder: (BuildContext context) =>
          _NameDialog(title: title, initial: initial),
    );
  }

  Future<void> _addType(BuildContext context, CatalogStore store) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? name = await _askName(context, l10n.addTagType);
    if (name == null || name.trim().isEmpty || !context.mounted) {
      return;
    }
    _run(context, () => store.addTagType(name.trim()));
  }

  Future<void> _addTag(
    BuildContext context,
    CatalogStore store,
    TagType type,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? name = await _askName(context, l10n.addTag);
    if (name == null || name.trim().isEmpty || !context.mounted) {
      return;
    }
    _run(context, () => store.addTag(tagTypeId: type.id, name: name.trim()));
  }

  Future<void> _renameType(
    BuildContext context,
    CatalogStore store,
    TagType type,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? name = await _askName(
      context,
      l10n.rename,
      initial: type.name,
    );
    if (name == null || name.trim().isEmpty || !context.mounted) {
      return;
    }
    if (name.trim() == type.name) {
      return;
    }
    _run(context, () => store.updateTagType(type.copyWith(name: name.trim())));
  }

  Future<void> _pickColor(
    BuildContext context,
    CatalogStore store,
    TagType type,
  ) async {
    final int? color = await showDialog<int>(
      context: context,
      builder: (BuildContext context) =>
          _TagColorDialog(initialColor: type.color),
    );
    if (color == null || color == type.color || !context.mounted) {
      return;
    }
    _run(context, () => store.updateTagType(type.copyWith(color: color)));
  }

  /// Кружок цвета вида тегов, открывающий выбор цвета.
  Widget _colorButton(
    BuildContext context, {
    required Key key,
    required int color,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      key: key,
      tooltip: AppLocalizations.of(context).tagTypeColor,
      onPressed: onPressed,
      constraints: const BoxConstraints.tightFor(width: 36, height: 36),
      padding: EdgeInsets.zero,
      icon: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: tagColorBackground(color),
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Future<void> _renameTag(
    BuildContext context,
    CatalogStore store,
    Tag tag,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? name = await _askName(
      context,
      l10n.rename,
      initial: tag.name,
    );
    if (name == null || name.trim().isEmpty || !context.mounted) {
      return;
    }
    if (name.trim() == tag.name) {
      return;
    }
    _run(context, () => store.updateTag(tag.copyWith(name: name.trim())));
  }

  /// Показывает ошибку хранилища, не роняя экран (например, повтор названия).
  void _run(BuildContext context, VoidCallback action) {
    try {
      action();
    } on StateError {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).nameTaken)),
      );
    }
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

    return BaseScreen(
      nfcActive: false,
      title: Text(l10n.tagsTitle),
      actions: <Widget>[
        IconButton(
          tooltip: l10n.addTagType,
          onPressed: () => _addType(context, store),
          icon: const Icon(Icons.add),
        ),
      ],
      body: types.isEmpty
          ? Center(child: Text(l10n.tagsEmpty))
          : ListView(
              children: <Widget>[
                for (final TagType type in types) ...<Widget>[
                  ListTile(
                    title: Row(
                      children: <Widget>[
                        Flexible(child: Text(type.name)),
                        const SizedBox(width: 4),
                        _colorButton(
                          context,
                          key: ValueKey<String>('tag-type-color-${type.id}'),
                          color: type.color,
                          onPressed: () => _pickColor(context, store, type),
                        ),
                      ],
                    ),
                    subtitle: Text('${store.tagsOfType(type.id).length}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        IconButton(
                          tooltip: l10n.rename,
                          onPressed: () => _renameType(context, store, type),
                          icon: const Icon(Icons.edit_outlined),
                        ),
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
                      contentPadding: const EdgeInsets.only(
                        left: 32,
                        right: 16,
                      ),
                      dense: true,
                      title: Text(tag.name),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          IconButton(
                            tooltip: l10n.rename,
                            onPressed: () => _renameTag(context, store, tag),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            onPressed: () => _confirm(
                              context,
                              title: l10n.deleteTagTitle,
                              message: l10n.deleteTagMessage,
                              action: () => store.removeTag(tag.id),
                            ),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                  const Divider(height: 1),
                ],
              ],
            ),
    );
  }
}

/// Диалог выбора цвета вида тегов: палитра, «Отмена» и «Сохранить».
class _TagColorDialog extends StatefulWidget {
  const _TagColorDialog({required this.initialColor});

  final int initialColor;

  @override
  State<_TagColorDialog> createState() => _TagColorDialogState();
}

class _TagColorDialogState extends State<_TagColorDialog> {
  late int _color = widget.initialColor;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.tagTypeColor),
      content: SizedBox(
        width: double.maxFinite,
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            for (final int color in kTagTypeColors)
              _ColorSwatch(
                color: color,
                selected: color == _color,
                onTap: () => setState(() => _color = color),
              ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _color),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// Кружок цвета вида тегов в палитре диалога.
class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final int color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return InkWell(
      key: ValueKey<String>('tag-type-color-${color.toRadixString(16)}'),
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: tagColorBackground(color),
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? theme.colorScheme.onSurface : Colors.transparent,
            width: 3,
          ),
        ),
        child: selected
            ? Icon(Icons.check, color: tagColorForeground(color), size: 20)
            : null,
      ),
    );
  }
}

/// Диалог ввода названия. Контроллер живёт в состоянии диалога.
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, this.initial});

  final String title;
  final String? initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial ?? '');
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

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
        textCapitalization: TextCapitalization.sentences,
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
