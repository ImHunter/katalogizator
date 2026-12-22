import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_store.dart';
import '../../data/catalog_tree.dart';
import '../../data/item_sorter.dart';
import '../../data/models/entity.dart';
import '../../data/models/item.dart';
import '../../l10n/app_localizations.dart';
import 'catalog_controller.dart';
import 'catalog_filter_widgets.dart';
import 'catalog_tree_view.dart';

export 'catalog_controller.dart';

/// Каталог как переиспользуемый виджет: иерархия «якорь → коробки → вещи»,
/// встроенные поиск по слогам и фильтр по тегам.
///
/// Виджет не создаёт `Scaffold` и не знает про навигацию: его вставляют в тело
/// любого экрана, шапку и переходы задаёт хозяин. Кнопку «+» рисует сам виджет,
/// но что и как создать, решает хозяин по [CatalogCreateRequest].
class CatalogView extends StatefulWidget {
  const CatalogView({
    super.key,
    this.controller,
    this.onItemTap,
    this.onOpenEntity,
    this.onOpenCatalog,
    this.onCreate,
    this.showCreateButton = true,
    this.sorter = const AsIsItemSorter(),
    this.depth = EntityKind.item,
  });

  /// Если не передан, виджет создаст свой контроллер и будет им владеть.
  final CatalogController? controller;

  /// По умолчанию — ничего: хозяин решает, открывать карточку или нет.
  final ValueChanged<Item>? onItemTap;

  /// «Открыть карточку» из меню сущности. Работает для вещи, коробки и якоря.
  final ValueChanged<Entity>? onOpenEntity;

  /// «Открыть каталог» из меню сущности. Хозяин открывает новый экран каталога,
  /// чтобы возврат вёл назад, а не закрывал приложение.
  final ValueChanged<Entity>? onOpenCatalog;

  /// Нажатие на «+». Виджет передаёт вид сущности по глубине и предустановку
  /// из своего режима.
  final ValueChanged<CatalogCreateRequest>? onCreate;

  /// «+» можно спрятать там, где создание не нужно.
  final bool showCreateButton;

  /// Как сортировать вещи внутри коробки. По умолчанию — порядок поиска.
  final ItemSorter sorter;

  /// Глубина вывода: до вещи (по умолчанию), до коробки или до якоря.
  ///
  /// На глубинах ниже вещи показываются все сущности соответствующих уровней
  /// (включая пустые), а поиск и фильтр тегов скрыты — они относятся к вещам.
  final EntityKind depth;

  @override
  State<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<CatalogView> {
  late final CatalogController _controller =
      widget.controller ?? CatalogController();
  late final bool _ownsController = widget.controller == null;

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();

    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? _) {
        final String query = _controller.query.trim();
        final CatalogTree tree = store.catalogTree(
          query: _controller.query,
          tagIds: _controller.tagIds.toList(),
          onlyAnchorId: _controller.scope.anchorId,
          onlyBoxId: _controller.scope.boxId,
          // Без строки ранжировать нечего: порядок всегда алфавитный.
          // Со строкой порядок задаёт сортировщик (по умолчанию — FR-14).
          sorter: query.isEmpty ? const NameItemSorter() : widget.sorter,
          rankGroups: query.isNotEmpty,
          depth: widget.depth,
        );

        return Stack(
          children: <Widget>[
            Column(
              children: <Widget>[
                if (widget.depth == EntityKind.item) ...<Widget>[
                  CatalogSearchField(
                    hint: l10n.catalogSearchHint,
                    query: _controller.query,
                    onChanged: _controller.setQuery,
                  ),
                  CatalogTagFilter(
                    store: store,
                    selected: _controller.tagIds,
                    onToggle: _controller.toggleTag,
                  ),
                ],
                Expanded(
                  child: tree.isEmpty
                      ? CatalogEmptyState(store: store, depth: widget.depth)
                      : CatalogTreeView(
                          tree: tree,
                          store: store,
                          controller: _controller,
                          expandAll:
                              _controller.query.trim().isNotEmpty ||
                              _controller.tagIds.isNotEmpty,
                          onItemTap: widget.onItemTap,
                          onOpenEntity: widget.onOpenEntity,
                          onOpenCatalog: widget.onOpenCatalog,
                          depth: widget.depth,
                        ),
                ),
              ],
            ),
            if (widget.showCreateButton && widget.onCreate != null)
              Positioned(
                right: 16,
                bottom: 16,
                child: FloatingActionButton(
                  heroTag: 'catalog-add',
                  onPressed: () => widget.onCreate!(
                    CatalogCreateRequest(
                      kind: widget.depth,
                      preset: _controller.preset,
                    ),
                  ),
                  tooltip: switch (widget.depth) {
                    EntityKind.item => l10n.addItem,
                    EntityKind.box => l10n.addBox,
                    EntityKind.anchor => l10n.addAnchor,
                  },
                  child: const Icon(Icons.add),
                ),
              ),
          ],
        );
      },
    );
  }
}
