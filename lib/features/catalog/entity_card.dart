import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/settings/settings_storage.dart';
import '../../data/catalog_store.dart';
import '../../data/models/entity.dart';
import '../../data/photo_service.dart';
import '../../l10n/app_localizations.dart';
import 'entity_editable_text.dart';
import 'entity_photo_gallery.dart';
import 'entity_text_input.dart';

/// Базовая карточка сущности: наименование, описание и фотографии.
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
  @override
  Widget build(BuildContext context) {
    final CatalogStore store = context.watch<CatalogStore>();
    final Entity? entity = store.entityById(widget.entityId);
    if (entity == null) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        EntityEditableText(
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
          EntityEditableText(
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
        EntityPhotoGallery(
          entityId: entity.id,
          photoService: widget.photoService,
          storageMode: widget.storageMode,
        ),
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
    final String? value = await showEntityTextInput(
      context,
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
}
