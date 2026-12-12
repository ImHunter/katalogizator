import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_store.dart';
import '../../data/models/entity.dart';
import '../../data/models/item_photo.dart';
import '../../l10n/app_localizations.dart';

/// Базовая карточка сущности: наименование, описание, главное фото
/// и горизонтальная карусель всех фотографий.
///
/// Одна для вещи, коробки и якоря (FR-107). Всё, что специфично, хозяин
/// добавляет в [footer]: привязку вещи, якорь коробки, соседей якоря.
class EntityCard extends StatefulWidget {
  const EntityCard({
    super.key,
    required this.entityId,
    this.addPhoto,
    this.footer,
    this.autoEditName = false,
  });

  final String entityId;

  /// Откуда взять путь нового фото. `null` — пока не реализовано.
  final Future<String?> Function()? addPhoto;

  /// Дополнительные блоки под каруселью.
  final Widget? footer;

  /// Сразу открыть поле наименования — для только что созданной вещи.
  final bool autoEditName;

  @override
  State<EntityCard> createState() => _EntityCardState();
}

class _EntityCardState extends State<EntityCard> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final CatalogStore store = context.watch<CatalogStore>();
    final Entity? entity = store.entityById(widget.entityId);
    if (entity == null) {
      return const SizedBox.shrink();
    }
    final List<ItemPhoto> photos = entity.photos;
    final int selected =
        photos.isEmpty ? 0 : _selected.clamp(0, photos.length - 1);
    // Главное фото — всегда первое в массиве (номер 0). Крупно может быть
    // показано любое выбранное фото, но главное от этого не меняется.
    final ItemPhoto? largePhoto = photos.isEmpty ? null : photos[selected];

    final AppLocalizations l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _EditableText(
          value: entity.name,
          style: Theme.of(context).textTheme.headlineSmall,
          startEditing: widget.autoEditName,
          onChanged: (String value) => _rename(store, entity, value),
        ),
        const SizedBox(height: 8),
        if (entity.description.trim().isEmpty)
          TextButton(
            onPressed: () => _editDescription(store, entity, ''),
            child: Text(l10n.entityAddDescription),
          )
        else
          _EditableText(
            value: entity.description,
            style: Theme.of(context).textTheme.bodyMedium,
            onChanged: (String value) =>
                _rename(store, entity, null, description: value),
          ),
        const SizedBox(height: 16),
        if (largePhoto == null)
          _NoPhotoPlaceholder(text: l10n.entityNoPhoto)
        else
          GestureDetector(
            onLongPress: () => _photoMenu(store, entity, photos, selected),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: _Photo(path: largePhoto.path, fit: BoxFit.cover),
            ),
          ),
        const SizedBox(height: 12),
        SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: photos.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (BuildContext context, int index) {
              if (index == photos.length) {
                return _AddPhotoButton(onTap: () => _addPhoto(store, entity));
              }
              final bool isSelected = index == selected;
              return GestureDetector(
                onTap: () => setState(() => _selected = index),
                onLongPress: () => _photoMenu(store, entity, photos, index),
                child: Container(
                  width: 70,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outlineVariant,
                      width: isSelected ? 3 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _Photo(path: photos[index].path, fit: BoxFit.cover),
                ),
              );
            },
          ),
        ),
        if (widget.footer != null) ...<Widget>[
          const SizedBox(height: 16),
          widget.footer!,
        ],
      ],
    );
  }

  void _rename(
    CatalogStore store,
    Entity entity,
    String? name, {
    String? description,
  }) {
    final String? trimmedName = name?.trim();
    if (trimmedName != null && trimmedName.isEmpty) {
      return;
    }
    store.updateEntity(
      entity.withText(name: trimmedName, description: description?.trim()),
    );
  }

  Future<void> _editDescription(
    CatalogStore store,
    Entity entity,
    String initial,
  ) async {
    final String? value = await _askText(
      title: AppLocalizations.of(context).itemDescriptionLabel,
      initial: initial,
    );
    if (value == null) {
      return;
    }
    _rename(store, entity, null, description: value);
  }

  Future<void> _addPhoto(CatalogStore store, Entity entity) async {
    final Future<String?> Function()? picker = widget.addPhoto;
    if (picker == null) {
      _notifyComingSoon();
      return;
    }
    final String? path = await picker();
    if (path == null || path.trim().isEmpty) {
      return;
    }
    final int newIndex = entity.photos.length;
    store.addPhoto(entity.id, photoPath: path.trim());
    setState(() => _selected = newIndex);
  }

  Future<void> _photoMenu(
    CatalogStore store,
    Entity entity,
    List<ItemPhoto> photos,
    int index,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ItemPhoto photo = photos[index];
    final bool isMain = index == 0;
    final _PhotoAction? action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              enabled: !isMain,
              leading: const Icon(Icons.star_outline),
              title: Text(l10n.photoMakeDefault),
              onTap: isMain
                  ? null
                  : () => Navigator.pop(context, _PhotoAction.makeDefault),
            ),
            ListTile(
              leading: const Icon(Icons.swap_horiz),
              title: Text(l10n.photoReplace),
              onTap: () => Navigator.pop(context, _PhotoAction.replace),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(l10n.photoDelete),
              onTap: () => Navigator.pop(context, _PhotoAction.delete),
            ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) {
      return;
    }
    switch (action) {
      case _PhotoAction.makeDefault:
        store.setDefaultPhoto(entity.id, photo.path);
        setState(() => _selected = 0);
        break;
      case _PhotoAction.replace:
        _notifyComingSoon();
        break;
      case _PhotoAction.delete:
        final bool? confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            title: Text(l10n.photoDeleteTitle),
            content: Text(l10n.photoDeleteMessage),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.deleteConfirm),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) {
          break;
        }
        store.removePhoto(entity.id, photo.path);
        setState(() => _selected = 0);
        break;
    }
  }

  Future<String?> _askText({
    required String title,
    required String initial,
  }) {
    return showDialog<String>(
      context: context,
      builder: (BuildContext context) =>
          _TextInputDialog(title: title, initial: initial),
    );
  }

  void _notifyComingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).photoComingSoon)),
    );
  }
}

enum _PhotoAction { makeDefault, replace, delete }

/// Диалог ввода строки. Контроллер живёт в состоянии диалога и освобождается
/// вместе с ним — иначе поле обращается к уже освобождённому контроллеру.
class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({required this.title, required this.initial});

  final String title;
  final String initial;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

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

/// Текст, который по тапу превращается в поле ввода.
class _EditableText extends StatefulWidget {
  const _EditableText({
    required this.value,
    required this.onChanged,
    this.style,
    this.startEditing = false,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final TextStyle? style;

  /// Открыть поле ввода сразу, не дожидаясь тапа.
  final bool startEditing;

  @override
  State<_EditableText> createState() => _EditableTextState();
}

class _EditableTextState extends State<_EditableText> {
  late bool _editing = widget.startEditing;
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing) {
        _commit();
      }
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _commit() {
    setState(() => _editing = false);
    widget.onChanged(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    if (!_editing) {
      return GestureDetector(
        onTap: () {
          _controller.text = widget.value;
          setState(() => _editing = true);
          _focus.requestFocus();
        },
        child: Text(widget.value, style: widget.style),
      );
    }
    return TextField(
      controller: _controller,
      focusNode: _focus,
      style: widget.style,
      autofocus: true,
      maxLines: null,
      onSubmitted: (_) => _commit(),
      decoration: const InputDecoration(isDense: true),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.path, required this.fit});

  final String path;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.file(
      File(path),
      fit: fit,
      errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
          _NoPhotoPlaceholder(
        text: AppLocalizations.of(context).entityNoPhoto,
      ),
    );
  }
}

class _NoPhotoPlaceholder extends StatelessWidget {
  const _NoPhotoPlaceholder({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      height: 76,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.image_outlined, color: colors.onSurfaceVariant),
          Text(text, style: TextStyle(color: colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _AddPhotoButton extends StatelessWidget {
  const _AddPhotoButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 70,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Icon(Icons.add_a_photo_outlined, color: colors.primary),
      ),
    );
  }
}
