import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/settings/settings_storage.dart';
import '../../core/undo_snack_bar.dart';
import '../../data/catalog_store.dart';
import '../../data/catalog_undo.dart';
import '../../data/models/entity.dart';
import '../../data/models/item_photo.dart';
import '../../data/photo_service.dart';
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
    this.photoService,
    this.storageMode = PhotoStorageMode.database,
    this.tagStatus,
    this.footer,
  });

  final String entityId;

  /// Конвейер фото. `null` — добавление пока недоступно.
  final PhotoService? photoService;

  /// Куда сохранять новые фото.
  final PhotoStorageMode storageMode;

  /// Строка состояния NFC-метки; `null` — у сущности нет метки.
  final Widget? tagStatus;

  /// Дополнительные блоки под каруселью.
  final Widget? footer;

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
    final int selected = photos.isEmpty
        ? 0
        : _selected.clamp(0, photos.length - 1);

    final AppLocalizations l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _EditableText(
          value: entity.name,
          style: Theme.of(context).textTheme.headlineSmall,
          textCapitalization: TextCapitalization.sentences,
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
        if (widget.tagStatus != null) ...<Widget>[
          const SizedBox(height: 12),
          widget.tagStatus!,
        ],
        const SizedBox(height: 16),
        if (widget.footer != null) ...<Widget>[
          widget.footer!,
          const SizedBox(height: 16),
        ],
        _PhotoHeader(
          count: photos.length,
          onAdd: () => _addPhoto(store, entity),
        ),
        if (photos.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          GestureDetector(
            onLongPress: () => _photoMenu(store, entity, photos, selected),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: _Photo(
                key: ValueKey<String>('main-photo-${photos[selected].id}'),
                photo: photos[selected],
                fit: BoxFit.cover,
                loadBytes: store.photoBytes,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (BuildContext context, int index) {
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
                    child: _Photo(
                      key: ValueKey<String>('photo-${photos[index].id}'),
                      photo: photos[index],
                      fit: BoxFit.cover,
                      loadBytes: store.photoBytes,
                    ),
                  ),
                );
              },
            ),
          ),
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
    // Пока диалог был открыт, наименование могли изменить: берём свежую копию,
    // иначе старый снимок затрёт новое название.
    final Entity? current = store.entityById(entity.id);
    if (current == null) {
      return;
    }
    _rename(store, current, null, description: value);
  }

  Future<void> _addPhoto(CatalogStore store, Entity entity) async {
    final PhotoDraft? draft = await _pickDraft();
    if (draft == null) {
      return;
    }
    final int newIndex = entity.photos.length;
    store.addPhoto(
      entity.id,
      path: draft.path,
      bytes: draft.bytes,
      origin: draft.origin,
      sourcePath: draft.sourcePath,
      createdAt: draft.createdAt,
      modifiedAt: draft.modifiedAt,
    );
    setState(() => _selected = newIndex);
  }

  Future<void> _replacePhoto(
    CatalogStore store,
    Entity entity,
    ItemPhoto photo,
  ) async {
    final PhotoDraft? draft = await _pickDraft();
    if (draft == null) {
      return;
    }
    store.replacePhoto(
      entity.id,
      photo.id,
      path: draft.path,
      bytes: draft.bytes,
      origin: draft.origin,
      sourcePath: draft.sourcePath,
      createdAt: draft.createdAt,
      modifiedAt: draft.modifiedAt,
    );
  }

  /// Выбор источника и подготовка файла. `null` — отменили или не вышло.
  Future<PhotoDraft?> _pickDraft() async {
    final PhotoService? service = widget.photoService;
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (service == null) {
      _notifyComingSoon();
      return null;
    }
    final PhotoSource? source = await showModalBottomSheet<PhotoSource>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.photoSourceCamera),
              onTap: () => Navigator.pop(context, PhotoSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.photoSourceGallery),
              onTap: () => Navigator.pop(context, PhotoSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) {
      return null;
    }
    try {
      return await service.pick(source, mode: widget.storageMode);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.photoPickFailed)));
      }
      return null;
    }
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
              leading: const Icon(Icons.edit_outlined),
              title: Text(l10n.photoCaption),
              onTap: () => Navigator.pop(context, _PhotoAction.caption),
            ),
            ListTile(
              iconColor: Theme.of(context).colorScheme.error,
              textColor: Theme.of(context).colorScheme.error,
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
        store.setDefaultPhoto(entity.id, photo.id);
        setState(() => _selected = 0);
        break;
      case _PhotoAction.replace:
        await _replacePhoto(store, entity, photo);
        break;
      case _PhotoAction.caption:
        final String? caption = await _askText(
          title: l10n.photoCaption,
          initial: photo.caption,
        );
        if (caption != null && mounted) {
          store.updatePhotoCaption(entity.id, photo.id, caption);
        }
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
        final CatalogUndo? undo = await store.removePhoto(entity.id, photo.id);
        if (!mounted) {
          break;
        }
        setState(() => _selected = 0);
        if (undo != null) {
          showUndoSnackBar(
            context,
            message: l10n.entityDeleted,
            onUndo: undo.undo,
          );
        }
        break;
    }
  }

  Future<String?> _askText({required String title, required String initial}) {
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

enum _PhotoAction { makeDefault, replace, caption, delete }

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
    this.textCapitalization = TextCapitalization.none,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final TextStyle? style;

  /// Автоматическая капитализация вводимого названия.
  final TextCapitalization textCapitalization;

  @override
  State<_EditableText> createState() => _EditableTextState();
}

class _EditableTextState extends State<_EditableText> {
  bool _editing = false;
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
    if (!_editing) {
      return;
    }
    final String value = _controller.text;
    setState(() => _editing = false);
    if (value != widget.value) {
      widget.onChanged(value);
    }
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
      textCapitalization: widget.textCapitalization,
      maxLines: null,
      onTapOutside: (_) => _focus.unfocus(),
      onSubmitted: (_) => _commit(),
      decoration: const InputDecoration(isDense: true),
    );
  }
}

class _Photo extends StatefulWidget {
  const _Photo({
    super.key,
    required this.photo,
    required this.fit,
    required this.loadBytes,
  });

  final ItemPhoto photo;
  final BoxFit fit;
  final Future<Uint8List?> Function(ItemPhoto photo) loadBytes;

  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> {
  Future<Uint8List?>? _pending;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void didUpdateWidget(covariant _Photo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.photo.bytes != null || !widget.photo.inDatabase) {
      _pending = null;
      return;
    }
    if (widget.photo.id != oldWidget.photo.id ||
        _pending == null ||
        oldWidget.photo.bytes != null ||
        !oldWidget.photo.inDatabase) {
      _prepare();
    }
  }

  void _prepare() {
    final ItemPhoto photo = widget.photo;
    _pending = photo.bytes == null && photo.inDatabase
        ? widget.loadBytes(photo)
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final ItemPhoto photo = widget.photo;
    final Uint8List? bytes = photo.bytes;
    if (bytes != null) {
      return Image.memory(
        bytes,
        fit: widget.fit,
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
            _NoPhotoPlaceholder(
              text: AppLocalizations.of(context).entityNoPhoto,
            ),
      );
    }
    if (photo.inDatabase) {
      final Future<Uint8List?>? pending = _pending;
      if (pending == null) {
        return _NoPhotoPlaceholder(
          text: AppLocalizations.of(context).entityNoPhoto,
        );
      }
      return FutureBuilder<Uint8List?>(
        future: pending,
        builder: (BuildContext context, AsyncSnapshot<Uint8List?> snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final Uint8List? data = snapshot.data;
          if (data == null || data.isEmpty) {
            return _NoPhotoPlaceholder(
              text: AppLocalizations.of(context).entityNoPhoto,
            );
          }
          return Image.memory(
            data,
            fit: widget.fit,
            errorBuilder:
                (BuildContext context, Object error, StackTrace? stack) =>
                    _NoPhotoPlaceholder(
                      text: AppLocalizations.of(context).entityNoPhoto,
                    ),
          );
        },
      );
    }
    final String? filePath = photo.path;
    if (filePath == null || filePath.isEmpty) {
      return _NoPhotoPlaceholder(
        text: AppLocalizations.of(context).entityNoPhoto,
      );
    }
    return Image.file(
      File(filePath),
      fit: widget.fit,
      errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
          _NoPhotoPlaceholder(text: AppLocalizations.of(context).entityNoPhoto),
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
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          // В узкой миниатюре текст не помещается — остаётся только иконка.
          final bool compact = constraints.maxHeight < 90;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.image_outlined,
                size: compact ? 20 : 24,
                color: colors.onSurfaceVariant,
              ),
              if (!compact)
                Text(text, style: TextStyle(color: colors.onSurfaceVariant)),
            ],
          );
        },
      ),
    );
  }
}

/// Заголовок блока фото: количество и кнопка добавления в одной строке.
class _PhotoHeader extends StatelessWidget {
  const _PhotoHeader({required this.count, required this.onAdd});

  final int count;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            l10n.photoCount(count),
            style: theme.textTheme.titleSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_a_photo_outlined),
          label: Text(l10n.photoAdd),
        ),
      ],
    );
  }
}
