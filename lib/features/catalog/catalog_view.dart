import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/tag_colors.dart';
import '../../core/undo_snack_bar.dart';
import '../../data/catalog_store.dart';
import '../../data/catalog_undo.dart';
import '../../data/catalog_tree.dart';
import '../../data/item_sorter.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../data/models/item.dart';
import '../../data/models/tag.dart';
import '../../l10n/app_localizations.dart';
import 'confirm.dart';
import 'entity_icons.dart';

/// Что показывает виджет каталога.
@immutable
class CatalogScope {
  const CatalogScope.all() : anchorId = null, boxId = null;

  const CatalogScope.anchor(String this.anchorId) : boxId = null;

  const CatalogScope.box(String this.boxId) : anchorId = null;

  final String? anchorId;
  final String? boxId;

  bool get isAll => anchorId == null && boxId == null;
}

/// Что подставить новой сущности, если виджет открыт не «Показать всё».
@immutable
class CatalogPreset {
  const CatalogPreset({this.anchorId, this.boxId});

  final String? anchorId;
  final String? boxId;

  bool get isEmpty => anchorId == null && boxId == null;
}

/// Запрос «+»: сущность какого вида создать и с какой предустановкой.
@immutable
class CatalogCreateRequest {
  const CatalogCreateRequest({required this.kind, required this.preset});

  final EntityKind kind;
  final CatalogPreset preset;
}

/// Состояние виджета каталога: что показать и какие фильтры включены.
///
/// Хозяин экрана может держать контроллер у себя и командовать виджетом:
/// `showAll()`, `showAnchor(id)`, `showBox(id)`.
class CatalogController extends ChangeNotifier {
  factory CatalogController({CatalogScope scope = const CatalogScope.all()}) =>
      CatalogController._(scope);

  CatalogController._(this._scope);

  CatalogScope _scope;
  String _query = '';
  final Set<String> _tagIds = <String>{};

  CatalogScope get scope => _scope;
  String get query => _query;
  Set<String> get tagIds => Set<String>.unmodifiable(_tagIds);

  /// Что предустановить новой сущности: якорь, коробку или ничего.
  CatalogPreset get preset =>
      CatalogPreset(anchorId: _scope.anchorId, boxId: _scope.boxId);

  void showAll() {
    _scope = const CatalogScope.all();
    notifyListeners();
  }

  void showAnchor(String anchorId) {
    _scope = CatalogScope.anchor(anchorId);
    notifyListeners();
  }

  void showBox(String boxId) {
    _scope = CatalogScope.box(boxId);
    notifyListeners();
  }

  void setQuery(String value) {
    if (_query == value) {
      return;
    }
    _query = value;
    notifyListeners();
  }

  void toggleTag(String tagId) {
    if (!_tagIds.remove(tagId)) {
      _tagIds.add(tagId);
    }
    notifyListeners();
  }

  void clearFilters() {
    _query = '';
    _tagIds.clear();
    notifyListeners();
  }
}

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
                  _SearchField(
                    hint: l10n.catalogSearchHint,
                    query: _controller.query,
                    onChanged: _controller.setQuery,
                  ),
                  _TagFilter(
                    store: store,
                    selected: _controller.tagIds,
                    onToggle: _controller.toggleTag,
                  ),
                ],
                Expanded(
                  child: tree.isEmpty
                      ? _EmptyCatalog(store: store, depth: widget.depth)
                      : _TreeList(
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

class _SearchField extends StatefulWidget {
  const _SearchField({
    required this.hint,
    required this.query,
    required this.onChanged,
  });

  final String hint;
  final String query;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final TextEditingController _text = TextEditingController(
    text: widget.query,
  );

  @override
  void didUpdateWidget(covariant _SearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Внешний сброс фильтров (clearFilters) должен дойти до поля.
    if (widget.query != _text.text) {
      _text.value = TextEditingValue(
        text: widget.query,
        selection: TextSelection.collapsed(offset: widget.query.length),
      );
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextField(
        controller: _text,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          hintText: widget.hint,
          prefixIcon: const Icon(Icons.search),
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

class _TagFilter extends StatelessWidget {
  const _TagFilter({
    required this.store,
    required this.selected,
    required this.onToggle,
  });

  final CatalogStore store;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final List<Tag> tags = store.tags;
    if (tags.isEmpty) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: tags.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final Tag tag = tags[index];
          final bool isSelected = selected.contains(tag.id);
          final int argb = store.colorOfTag(tag);
          final ColorScheme colors = Theme.of(context).colorScheme;
          final Color background = tagColorBackground(argb);
          return Center(
            child: FilterChip(
              label: Text(tag.name),
              selected: isSelected,
              onSelected: (_) => onToggle(tag.id),
              backgroundColor: isSelected
                  ? background
                  : tagFilterBackground(argb, colors.surface),
              selectedColor: background,
              side: BorderSide(color: background),
              labelStyle: TextStyle(
                color: isSelected ? tagColorForeground(argb) : colors.onSurface,
              ),
              checkmarkColor: tagColorForeground(argb),
            ),
          );
        },
      ),
    );
  }
}

class _TreeList extends StatelessWidget {
  const _TreeList({
    required this.tree,
    required this.store,
    required this.controller,
    required this.expandAll,
    required this.onItemTap,
    required this.onOpenEntity,
    required this.onOpenCatalog,
    required this.depth,
  });

  final CatalogTree tree;
  final CatalogStore store;
  final CatalogController controller;

  /// При поиске раскрываем все якоря, иначе совпадения спрятаны.
  final bool expandAll;
  final ValueChanged<Item>? onItemTap;
  final ValueChanged<Entity>? onOpenEntity;
  final ValueChanged<Entity>? onOpenCatalog;
  final EntityKind depth;

  /// Заголовок сущности на всю ширину строки.
  ///
  /// Долгий тап должен срабатывать не только по тексту, но и по пустому месту
  /// и подписи — иначе на телефоне в него трудно попасть.
  Widget _entityHeader(
    BuildContext context, {
    required Entity entity,
    required String title,
    String? subtitle,
  }) {
    final TextStyle? subtitleStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return GestureDetector(
      key: ValueKey<String>('entity-header-${entity.id}'),
      behavior: HitTestBehavior.opaque,
      onLongPress: () => _entityMenu(context, entity),
      child: SizedBox(
        width: double.infinity,
        child: Row(
          children: <Widget>[
            Icon(
              entityKindIcon(entity.kind),
              size: 20,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(title),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: subtitleStyle,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Заголовок коробки для строки каталога.
  Widget _boxTitle(BuildContext context, BoxNode box, AppLocalizations l10n) {
    final Box? boxEntity = box.box;
    if (boxEntity == null) {
      return Text(l10n.catalogWithoutBox);
    }
    return _entityHeader(
      context,
      entity: boxEntity,
      title: _boxLabel(boxEntity),
      subtitle: _boxSubtitle(boxEntity),
    );
  }

  /// Долгий тап по сущности: меню зависит от её вида.
  ///
  /// «Открыть каталог» есть только у коробки и якоря — это свойство модели
  /// (`Entity.hasCatalog`), а не проверка типа в виджете.
  Future<void> _entityMenu(BuildContext context, Entity entity) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final _EntityAction? action = await showModalBottomSheet<_EntityAction>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.article_outlined),
              title: Text(l10n.entityOpenCard),
              onTap: () => Navigator.pop(context, _EntityAction.openCard),
            ),
            if (entity.hasCatalog)
              ListTile(
                leading: const Icon(Icons.account_tree_outlined),
                title: Text(l10n.entityOpenCatalog),
                onTap: () => Navigator.pop(context, _EntityAction.openCatalog),
              ),
            ListTile(
              iconColor: Theme.of(context).colorScheme.error,
              textColor: Theme.of(context).colorScheme.error,
              leading: const Icon(Icons.delete_outline),
              title: Text(l10n.delete),
              onTap: () => Navigator.pop(context, _EntityAction.delete),
            ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) {
      return;
    }
    switch (action) {
      case _EntityAction.openCard:
        onOpenEntity?.call(entity);
        break;
      case _EntityAction.openCatalog:
        if (onOpenCatalog != null) {
          onOpenCatalog!(entity);
        } else if (entity.kind == EntityKind.anchor) {
          controller.showAnchor(entity.id);
        } else {
          controller.showBox(entity.id);
        }
        break;
      case _EntityAction.delete:
        await _delete(context, entity);
        break;
    }
  }

  Future<void> _delete(BuildContext context, Entity entity) async {
    final bool confirmed = await confirmEntityDeletion(context, entity);
    if (!confirmed || !context.mounted) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogUndo? undo = await store.removeEntity(entity.id);
    if (!context.mounted) {
      return;
    }
    if (controller.scope.anchorId == entity.id ||
        controller.scope.boxId == entity.id) {
      controller.showAll();
    }
    if (undo != null) {
      showUndoSnackBar(context, message: l10n.entityDeleted, onUndo: undo.undo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (depth == EntityKind.anchor) {
      return ListView.builder(
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: tree.anchors.length,
        itemBuilder: (BuildContext context, int index) {
          final Anchor? anchor = tree.anchors[index].anchor;
          if (anchor == null) {
            return const SizedBox.shrink();
          }
          return ListTile(
            title: _entityHeader(
              context,
              entity: anchor,
              title: _anchorLabel(anchor),
              subtitle: _anchorSubtitle(anchor),
            ),
          );
        },
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: tree.anchors.length,
      itemBuilder: (BuildContext context, int index) {
        final AnchorNode anchor = tree.anchors[index];
        final Anchor? anchorEntity = anchor.anchor;
        final Widget title = anchorEntity == null
            ? Text(l10n.catalogWithoutAnchor)
            : _entityHeader(
                context,
                entity: anchorEntity,
                title: _anchorLabel(anchorEntity),
                subtitle: _anchorSubtitle(anchorEntity),
              );
        if (anchor.boxes.isEmpty) {
          return ListTile(title: title);
        }
        return ExpansionTile(
          key: PageStorageKey<String>(
            'anchor-${anchorEntity?.id ?? 'none'}-${expandAll ? 'search' : ''}',
          ),
          initiallyExpanded: expandAll || index == 0,
          title: title,
          children: <Widget>[
            for (final BoxNode box in anchor.boxes)
              if (depth == EntityKind.box)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 32),
                  title: _boxTitle(context, box, l10n),
                )
              else if (box.items.isEmpty)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 32),
                  title: _boxTitle(context, box, l10n),
                )
              else
                ExpansionTile(
                  key: PageStorageKey<String>('box-${box.box?.id ?? 'none'}'),
                  initiallyExpanded: true,
                  tilePadding: const EdgeInsets.symmetric(horizontal: 32),
                  title: _boxTitle(context, box, l10n),
                  children: <Widget>[
                    for (final Item item in box.items)
                      _ItemTile(
                        item: item,
                        store: store,
                        onTap: onItemTap,
                        onLongPress: () => _entityMenu(context, item),
                      ),
                  ],
                ),
          ],
        );
      },
    );
  }
}

enum _EntityAction { openCard, openCatalog, delete }

class _ItemTile extends StatelessWidget {
  const _ItemTile({
    required this.item,
    required this.store,
    this.onTap,
    this.onLongPress,
  });

  final Item item;
  final CatalogStore store;
  final ValueChanged<Item>? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final List<Tag> tags = store.tagsOfItem(item.id);
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 56, right: 16),
      title: Text(item.name),
      subtitle: tags.isEmpty
          ? null
          : Text(tags.map((Tag tag) => tag.name).join(' · ')),
      onTap: onTap == null ? null : () => onTap!(item),
      onLongPress: onLongPress,
    );
  }
}

class _EmptyCatalog extends StatelessWidget {
  const _EmptyCatalog({required this.store, required this.depth});

  final CatalogStore store;
  final EntityKind depth;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool catalogIsEmpty = switch (depth) {
      EntityKind.item => store.items.isEmpty,
      EntityKind.box => store.anchors.isEmpty && store.boxes.isEmpty,
      EntityKind.anchor => store.anchors.isEmpty,
    };
    final String hint = switch (depth) {
      EntityKind.item => l10n.catalogEmptyHint,
      EntityKind.box => l10n.catalogEmptyHintBox,
      EntityKind.anchor => l10n.catalogEmptyHintAnchor,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              catalogIsEmpty ? l10n.catalogEmpty : l10n.catalogNoResults,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (catalogIsEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Заголовок уровня: наименование, описание, а если их нет — NFC-код.
String _anchorLabel(Anchor anchor) =>
    anchorTitle(anchor) ?? anchor.nfcUid ?? anchor.id;

String _boxLabel(Box box) => boxTitle(box) ?? box.nfcUid ?? box.id;

/// Описание показывается второй строкой, только если есть наименование.
String? _anchorSubtitle(Anchor anchor) =>
    _subtitleOf(anchor.name, anchor.description);

String? _boxSubtitle(Box box) => _subtitleOf(box.name, box.description);

String? _subtitleOf(String name, String description) {
  final String text = description.trim();
  return name.trim().isNotEmpty && text.isNotEmpty ? text : null;
}
