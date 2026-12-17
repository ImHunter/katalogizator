import 'package:material_ui/material_ui.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/data/photo_service.dart';
import 'package:katalogizator/features/catalog/catalog_view.dart';
import 'package:katalogizator/features/catalog/entity_icons.dart';
import 'package:katalogizator/features/catalog/name_dialog.dart';
import 'package:katalogizator/features/catalog/tags_page.dart';
import 'package:katalogizator/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import 'entity_page.dart';

/// Главный экран прототипа: каталог и меню с тегами.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    super.key,
    required this.photoService,
    this.initialScope = const CatalogScope.all(),
  });

  final PhotoService photoService;
  final CatalogScope initialScope;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  late final CatalogController _controller = CatalogController(
    scope: widget.initialScope,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openCatalog(Entity entity) async {
    final CatalogScope scope = entity.kind == EntityKind.anchor
        ? CatalogScope.anchor(entity.id)
        : CatalogScope.box(entity.id);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CatalogScreen(
          photoService: widget.photoService,
          initialScope: scope,
        ),
      ),
    );
  }

  Future<void> _openEntity(Entity entity) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            EntityPage(entityId: entity.id, photoService: widget.photoService),
      ),
    );
  }

  Future<void> _createItem(CatalogCreateRequest request) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? name = await showNameDialog(
      context,
      title: l10n.itemNewTitle,
      label: l10n.nameLabel,
    );
    if (name == null || !mounted) {
      return;
    }
    final CatalogStore store = context.read<CatalogStore>();
    final String? boxId =
        request.preset.boxId != null &&
            store.boxById(request.preset.boxId!) != null
        ? request.preset.boxId
        : null;
    final String? anchorId =
        request.preset.anchorId != null &&
            store.anchorById(request.preset.anchorId!) != null
        ? request.preset.anchorId
        : null;
    final item = store.addItem(
      name: name,
      boxId: boxId,
      anchorId: boxId == null ? anchorId : null,
    );
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            EntityPage(entityId: item.id, photoService: widget.photoService),
      ),
    );
  }

  void _openTags() {
    Navigator.of(context)
        .push<void>(MaterialPageRoute<void>(builder: (_) => const TagsPage()));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();

    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? _) {
        final CatalogScope scope = _controller.scope;
        final Box? box = scope.boxId == null
            ? null
            : store.boxById(scope.boxId!);
        final Anchor? anchor = scope.anchorId == null
            ? null
            : store.anchorById(scope.anchorId!);
        final Entity? scoped = box ?? anchor;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: <Widget>[
                if (scoped != null) ...<Widget>[
                  Icon(
                    entityKindIcon(scoped.kind),
                    key: const ValueKey<String>('catalog-scope-icon'),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(scoped?.name ?? l10n.catalogTitle),
                      if (scoped != null)
                        Text(
                          box != null
                              ? l10n.catalogOfBox
                              : l10n.catalogOfAnchor,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            actions: <Widget>[
              PopupMenuButton<void>(
                itemBuilder: (BuildContext context) => <PopupMenuEntry<void>>[
                  PopupMenuItem<void>(
                    onTap: _openTags,
                    child: Text(l10n.tagsTitle),
                  ),
                ],
              ),
            ],
          ),
          body: CatalogView(
            controller: _controller,
            onItemTap: _openEntity,
            onOpenEntity: _openEntity,
            onOpenCatalog: _openCatalog,
            onCreate: _createItem,
          ),
        );
      },
    );
  }
}
