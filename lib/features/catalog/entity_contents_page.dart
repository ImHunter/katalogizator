import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/base_screen.dart';
import '../../core/settings/settings_storage.dart';
import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../data/models/item.dart';
import '../../data/photo_service.dart';
import '../../l10n/app_localizations.dart';
import 'entity_contents_data.dart';
import 'entity_contents_view.dart';
import 'entity_icons.dart';
import 'entity_page.dart';

/// Маршрут экрана содержимого.
///
/// Живёт один на текущий просмотр: скан другой известной метки меняет
/// [entityId], и страница обновляется на месте, не наращивая стек (FR-192).
class EntityContentsRoute extends MaterialPageRoute<void> {
  EntityContentsRoute({
    required this.entityId,
    PhotoService? photoService,
    PhotoStorageMode storageMode = PhotoStorageMode.database,
  }) : super(
         builder: (BuildContext context) => EntityContentsPage(
           entityId: entityId,
           photoService: photoService,
           storageMode: storageMode,
         ),
       );

  /// Показываемая сущность; значение меняется при скане другой метки.
  final ValueNotifier<String> entityId;

  @override
  void dispose() {
    entityId.dispose();
    super.dispose();
  }
}

/// Экран «Содержимое»: вещи отсканированной коробки или якоря (FR-191).
class EntityContentsPage extends StatelessWidget {
  const EntityContentsPage({
    super.key,
    required this.entityId,
    this.photoService,
    this.storageMode = PhotoStorageMode.database,
  });

  /// Идентификатор текущей коробки или якоря.
  final ValueListenable<String> entityId;

  final PhotoService? photoService;
  final PhotoStorageMode storageMode;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: entityId,
      builder: (BuildContext context, String id, Widget? _) {
        return _EntityContentsBody(
          key: ValueKey<String>('entity-contents-$id'),
          entityId: id,
          photoService: photoService,
          storageMode: storageMode,
        );
      },
    );
  }
}

class _EntityContentsBody extends StatefulWidget {
  const _EntityContentsBody({
    super.key,
    required this.entityId,
    required this.photoService,
    required this.storageMode,
  });

  final String entityId;
  final PhotoService? photoService;
  final PhotoStorageMode storageMode;

  @override
  State<_EntityContentsBody> createState() => _EntityContentsBodyState();
}

class _EntityContentsBodyState extends State<_EntityContentsBody> {
  bool _missingScheduled = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final Box? box = store.boxById(widget.entityId);
    final Anchor? anchor = store.anchorById(widget.entityId);
    final Entity? entity = box ?? anchor;
    if (entity == null) {
      // Сущность удалили, пока экран был открыт: уходим из него.
      if (!_missingScheduled) {
        _missingScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Navigator.of(context).maybePop();
          }
        });
      }
      return const Scaffold(body: SizedBox.shrink());
    }

    final int itemCount = entityContentsEntries(store, entity).length;
    final String subtitle;
    if (entity is Box) {
      subtitle =
          '${l10n.entityKindBox} · ${l10n.contentsItemsCount(itemCount)}';
    } else {
      final Anchor anchorEntity = entity as Anchor;
      subtitle =
          '${l10n.entityKindAnchor} · '
          '${l10n.contentsBoxesCount(entityContentsBoxCount(store, anchorEntity))}, '
          '${l10n.contentsItemsCount(itemCount)}';
    }

    final ColorScheme colors = Theme.of(context).colorScheme;
    return BaseScreen(
      title: Row(
        children: <Widget>[
          EntityKindIcon(
            entity.kind,
            key: const ValueKey<String>('contents-kind-icon'),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  entity.name,
                  key: const ValueKey<String>('contents-title'),
                ),
                Text(
                  subtitle,
                  key: const ValueKey<String>('contents-subtitle'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: <Widget>[
        IconButton(
          key: const ValueKey<String>('contents-open-card'),
          tooltip: l10n.entityOpenCard,
          icon: const Icon(Icons.article_outlined),
          onPressed: () => _openCard(entity),
        ),
      ],
      body: EntityContentsView(entity: entity, onItemTap: _openItem),
    );
  }

  Future<void> _openItem(Item item) => _openCard(item);

  Future<void> _openCard(Entity entity) async {
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EntityPage(
          entityId: entity.id,
          photoService: widget.photoService,
          storageMode: widget.storageMode,
        ),
      ),
    );
  }
}
