import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_store.dart';
import '../../data/catalog_tree.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/item.dart';
import '../../data/models/tag.dart';
import '../../l10n/app_localizations.dart';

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

/// Что подставить новой вещи, если виджет открыт не «Показать всё».
@immutable
class CatalogPreset {
  const CatalogPreset({this.anchorId, this.boxId});

  final String? anchorId;
  final String? boxId;

  bool get isEmpty => anchorId == null && boxId == null;
}

/// Состояние виджета каталога: что показать и какие фильтры включены.
///
/// Хозяин экрана может держать контроллер у себя и командовать виджетом:
/// `showAll()`, `showAnchor(id)`, `showBox(id)`.
class CatalogController extends ChangeNotifier {
  CatalogScope _scope = const CatalogScope.all();
  String _query = '';
  final Set<String> _tagIds = <String>{};

  CatalogScope get scope => _scope;
  String get query => _query;
  Set<String> get tagIds => Set<String>.unmodifiable(_tagIds);

  /// Что предустановить новой вещи: якорь, коробку или ничего.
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
/// любого экрана, а шапку, FAB и переходы задаёт хозяин.
class CatalogView extends StatefulWidget {
  const CatalogView({
    super.key,
    this.controller,
    this.onItemTap,
    this.onCreate,
    this.showCreateButton = true,
  });

  /// Если не передан, виджет создаст свой контроллер и будет им владеть.
  final CatalogController? controller;

  /// По умолчанию — ничего: хозяин решает, открывать карточку или нет.
  final ValueChanged<Item>? onItemTap;

  /// Нажатие на «+». Виджет передаёт предустановку из своего режима.
  final ValueChanged<CatalogPreset>? onCreate;

  /// «+» можно спрятать там, где создание не нужно.
  final bool showCreateButton;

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
        final CatalogTree tree = store.catalogTree(
          query: _controller.query,
          tagIds: _controller.tagIds.toList(),
          onlyAnchorId: _controller.scope.anchorId,
          onlyBoxId: _controller.scope.boxId,
        );

        return Stack(
          children: <Widget>[
            Column(
              children: <Widget>[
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
                Expanded(
                  child: tree.isEmpty
                      ? _EmptyCatalog(store: store)
                      : _TreeList(
                          tree: tree,
                          store: store,
                          onItemTap: widget.onItemTap,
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
                  onPressed: () => widget.onCreate!(_controller.preset),
                  tooltip: l10n.addItem,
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
          return Center(
            child: FilterChip(
              label: Text(tag.name),
              selected: selected.contains(tag.id),
              onSelected: (_) => onToggle(tag.id),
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
    required this.onItemTap,
  });

  final CatalogTree tree;
  final CatalogStore store;
  final ValueChanged<Item>? onItemTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: tree.anchors.length,
      itemBuilder: (BuildContext context, int index) {
        final AnchorNode anchor = tree.anchors[index];
        return ExpansionTile(
          key: PageStorageKey<String>('anchor-${anchor.anchor?.id ?? 'none'}'),
          initiallyExpanded: index == 0,
          title: Text(
            anchor.anchor == null
                ? l10n.catalogWithoutAnchor
                : _anchorLabel(anchor.anchor!),
          ),
          subtitle: anchor.anchor == null
              ? null
              : _subtitleOrNull(_anchorSubtitle(anchor.anchor!)),
          children: <Widget>[
            for (final BoxNode box in anchor.boxes)
              ExpansionTile(
                key: PageStorageKey<String>('box-${box.box?.id ?? 'none'}'),
                initiallyExpanded: true,
                tilePadding: const EdgeInsets.symmetric(horizontal: 32),
                title: Text(
                  box.box == null
                      ? l10n.catalogWithoutBox
                      : _boxLabel(box.box!),
                ),
                subtitle: box.box == null
                    ? null
                    : _subtitleOrNull(_boxSubtitle(box.box!)),
                children: <Widget>[
                  for (final Item item in box.items)
                    _ItemTile(
                      item: item,
                      store: store,
                      onTap: onItemTap,
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item, required this.store, this.onTap});

  final Item item;
  final CatalogStore store;
  final ValueChanged<Item>? onTap;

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
    );
  }
}

class _EmptyCatalog extends StatelessWidget {
  const _EmptyCatalog({required this.store});

  final CatalogStore store;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool catalogIsEmpty = store.items.isEmpty;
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
                l10n.catalogEmptyHint,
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
String _anchorLabel(Anchor anchor) => anchorTitle(anchor) ?? anchor.nfcUid;

String _boxLabel(Box box) => boxTitle(box) ?? box.nfcUid;

/// Описание показывается второй строкой, только если есть наименование.
String? _anchorSubtitle(Anchor anchor) =>
    _subtitleOf(anchor.name, anchor.description);

String? _boxSubtitle(Box box) => _subtitleOf(box.name, box.description);

String? _subtitleOf(String name, String description) {
  final String text = description.trim();
  return name.trim().isNotEmpty && text.isNotEmpty ? text : null;
}

Widget? _subtitleOrNull(String? text) => text == null ? null : Text(text);
