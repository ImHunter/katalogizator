import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/base_screen.dart';
import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../data/models/nfc_entity.dart';
import '../../l10n/app_localizations.dart';
import 'entity_create_dialog.dart';
import 'entity_icons.dart';

/// Результат выбора в выборщике коробки или якоря.
///
/// [PickerResult.cleared] — пользователь выбрал «Без коробки» / «Без якоря».
@immutable
class PickerResult {
  const PickerResult.selected(this.id, {this.created = false})
    : cleared = false;

  const PickerResult.cleared() : id = null, cleared = true, created = false;

  final String? id;
  final bool cleared;

  /// Сущность только что создана кнопкой «+» в выборщике.
  final bool created;
}

/// Выбор коробки из карточки вещи.
///
/// Если [anchorId] задан, показываются только коробки этого якоря. Иначе —
/// все коробки. В конце списка всегда есть «Без коробки» (FR-166).
///
/// Длинный тап по коробке открывает меню «Открыть карточку» (FR-170).
/// Открытая из меню коробка остаётся в списке до конца выбора, даже если
/// перестала подходить под фильтр или поиск.
class BoxPickerPage extends StatelessWidget {
  const BoxPickerPage({
    super.key,
    this.anchorId,
    this.onOpenBox,
    this.showClear = true,
    this.excludeIds = const <String>{},
    this.selectedId,
    this.showSelection = false,
  });

  final String? anchorId;

  /// Открыть карточку коробки из меню выборщика; `null` — меню недоступно.
  final Future<void> Function(Box box)? onOpenBox;

  /// Показывать ли строку «Без коробки».
  final bool showClear;

  /// Коробки, которые не предлагаются для выбора (например, уже с меткой).
  final Set<String> excludeIds;

  /// Текущая коробка поля; `null` — поле пустое.
  final String? selectedId;

  /// Отмечать ли текущее значение поля (FR-190).
  final bool showSelection;

  @override
  Widget build(BuildContext context) {
    final Future<void> Function(Box box)? openBox = onOpenBox;
    return _EntityPickerPage(
      kind: EntityKind.box,
      anchorId: anchorId,
      showClear: showClear,
      excludeIds: excludeIds,
      selectedId: selectedId,
      showSelection: showSelection,
      onOpenEntity: openBox == null
          ? null
          : (Entity entity) async {
              if (entity is Box) {
                await openBox(entity);
              }
            },
    );
  }
}

/// Выбор якоря из карточки вещи или коробки.
///
/// В конце списка — «Без якоря». Для вещи в коробке этот пункт недоступен
/// (FR-167). Длинный тап по якорю открывает меню «Открыть карточку»
/// (FR-170); открытый якорь остаётся в списке до конца выбора.
///
/// Для выбора соседа передаются [showClear] = false и [excludeIds] — текущий
/// якорь и уже выбранные соседи в список не попадают.
///
/// Если задан [forAnchorName], выборщик показывает, для какого якоря
/// выбирается сосед: заголовок «Выбрать соседа» и закреплённая строка
/// «Сосед для якоря „X“» под ним (FR-175).
class AnchorPickerPage extends StatelessWidget {
  const AnchorPickerPage({
    super.key,
    this.disableClear = false,
    this.showClear = true,
    this.excludeIds = const <String>{},
    this.onOpenAnchor,
    this.selectedId,
    this.showSelection = false,
    this.forAnchorName,
  });

  /// Показывать ли строку «Без якоря».
  final bool showClear;

  /// Якоря, которые не предлагаются для выбора (например, текущий якорь и
  /// его соседи при выборе соседа).
  final Set<String> excludeIds;

  final bool disableClear;

  /// Открыть карточку якоря из меню выборщика; `null` — меню недоступно.
  final Future<void> Function(Anchor anchor)? onOpenAnchor;

  /// Текущий якорь поля; `null` — поле пустое.
  final String? selectedId;

  /// Отмечать ли текущее значение поля (FR-190).
  final bool showSelection;

  /// Имя якоря, для которого выбирается сосед; `null` — обычный выбор якоря.
  final String? forAnchorName;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? forAnchorName = this.forAnchorName;
    final Future<void> Function(Anchor anchor)? openAnchor = onOpenAnchor;
    return _EntityPickerPage(
      kind: EntityKind.anchor,
      title: forAnchorName == null ? null : l10n.pickNeighborTitle,
      contextLabel: forAnchorName == null
          ? null
          : l10n.pickNeighborFor(forAnchorName),
      showClear: showClear,
      disableClear: disableClear,
      excludeIds: excludeIds,
      selectedId: selectedId,
      showSelection: showSelection,
      onOpenEntity: openAnchor == null
          ? null
          : (Entity entity) async {
              if (entity is Anchor) {
                await openAnchor(entity);
              }
            },
    );
  }
}

/// Общий выборщик коробки и якоря: поиск, список, «+», «Без …» и переход в
/// карточку по долгому тапу. Различия видов — только подписи и источник списка.
class _EntityPickerPage extends StatefulWidget {
  const _EntityPickerPage({
    required this.kind,
    this.anchorId,
    this.title,
    this.contextLabel,
    this.selectedId,
    this.showSelection = false,
    this.showClear = true,
    this.disableClear = false,
    this.excludeIds = const <String>{},
    this.onOpenEntity,
  }) : assert(kind == EntityKind.box || kind == EntityKind.anchor);

  final EntityKind kind;
  final String? anchorId;
  final String? title;
  final String? contextLabel;
  final String? selectedId;
  final bool showSelection;
  final bool showClear;
  final bool disableClear;
  final Set<String> excludeIds;
  final Future<void> Function(Entity entity)? onOpenEntity;

  @override
  State<_EntityPickerPage> createState() => _EntityPickerPageState();
}

class _EntityPickerPageState extends State<_EntityPickerPage> {
  final TextEditingController _search = TextEditingController();
  final Set<String> _keptIds = <String>{};
  String _query = '';

  bool get _isBox => widget.kind == EntityKind.box;
  String get _kindKey => _isBox ? 'box' : 'anchor';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final Entity? created = await createEntityInDialog(
      context,
      kind: widget.kind,
      anchorId: _isBox ? widget.anchorId : null,
    );
    if (!mounted || created == null) {
      return;
    }
    Navigator.of(context).pop(PickerResult.selected(created.id, created: true));
  }

  Future<void> _showMenu(Entity entity) async {
    final Future<void> Function(Entity entity)? onOpenEntity =
        widget.onOpenEntity;
    if (onOpenEntity == null) {
      return;
    }
    final bool open = await _showOpenCardMenu(context);
    if (!open || !mounted) {
      return;
    }
    setState(() => _keptIds.add(entity.id));
    await onOpenEntity(entity);
  }

  List<Entity> _entities(
    CatalogStore store,
    String query,
    String? liveAnchorId,
  ) {
    if (_isBox) {
      final List<Box> boxes =
          store.boxes.where((Box box) {
              if (widget.excludeIds.contains(box.id)) {
                return false;
              }
              if (_keptIds.contains(box.id)) {
                return true;
              }
              final bool matchesAnchor =
                  liveAnchorId == null || box.anchorId == liveAnchorId;
              final bool matchesQuery =
                  query.isEmpty || _fold(box.name).contains(query);
              return matchesAnchor && matchesQuery;
            }).toList()
            ..sort((Box a, Box b) => _fold(a.name).compareTo(_fold(b.name)));
      return boxes;
    }
    final List<Anchor> anchors =
        store.anchors.where((Anchor anchor) {
          if (widget.excludeIds.contains(anchor.id)) {
            return false;
          }
          if (_keptIds.contains(anchor.id)) {
            return true;
          }
          return query.isEmpty || _fold(anchor.name).contains(query);
        }).toList()..sort(
          (Anchor a, Anchor b) => _fold(a.name).compareTo(_fold(b.name)),
        );
    return anchors;
  }

  String? _liveAnchorId(CatalogStore store) {
    final String? anchorId = widget.anchorId;
    return anchorId != null && store.anchorById(anchorId) != null
        ? anchorId
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final String? liveAnchorId = _liveAnchorId(store);
    final String query = _fold(_query.trim());
    final List<Entity> entities = _entities(store, query, liveAnchorId);
    final String emptyHint = switch (widget.kind) {
      EntityKind.box =>
        query.isNotEmpty || liveAnchorId != null
            ? l10n.catalogNoResults
            : l10n.catalogEmptyHintBox,
      EntityKind.anchor =>
        query.isNotEmpty ? l10n.catalogNoResults : l10n.catalogEmptyHintAnchor,
      EntityKind.item => l10n.catalogEmptyHint,
    };
    final String clearLabel = _isBox
        ? l10n.catalogWithoutBox
        : l10n.catalogWithoutAnchor;
    final bool clearSelected =
        widget.showSelection && widget.selectedId == null;
    const TextStyle selectedStyle = TextStyle(fontWeight: FontWeight.w600);

    return BaseScreen(
      nfcActive: false,
      title: Text(
        widget.title ?? (_isBox ? l10n.pickBoxTitle : l10n.pickAnchorTitle),
      ),
      body: Stack(
        children: <Widget>[
          Column(
            children: <Widget>[
              if (widget.contextLabel != null)
                _PickerContext(label: widget.contextLabel!),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: TextField(
                  key: ValueKey<String>('picker-$_kindKey-search'),
                  controller: _search,
                  onChanged: (String value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: _isBox
                        ? l10n.pickBoxSearchHint
                        : l10n.pickAnchorSearchHint,
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 96),
                  children: <Widget>[
                    if (entities.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(emptyHint, textAlign: TextAlign.center),
                      ),
                    for (final Entity entity in entities)
                      _entityTile(
                        context,
                        store,
                        entity,
                        l10n,
                        liveAnchorId,
                        selectedStyle,
                      ),
                    if (widget.showClear)
                      ListTile(
                        key: ValueKey<String>('picker-clear-$_kindKey'),
                        enabled: !widget.disableClear,
                        selected: clearSelected,
                        leading: const Icon(Icons.link_off),
                        title: Text(
                          clearLabel,
                          style: clearSelected ? selectedStyle : null,
                        ),
                        onTap: widget.disableClear
                            ? null
                            : () =>
                                  Navigator.of(context)
                                      .pop(const PickerResult.cleared()),
                      ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton(
              key: ValueKey<String>('picker-add-$_kindKey'),
              heroTag: 'picker-add-$_kindKey',
              tooltip: _isBox ? l10n.addBox : l10n.addAnchor,
              onPressed: _create,
              child: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }

  Widget _entityTile(
    BuildContext context,
    CatalogStore store,
    Entity entity,
    AppLocalizations l10n,
    String? liveAnchorId,
    TextStyle? selectedStyle,
  ) {
    final bool selected =
        widget.showSelection && entity.id == widget.selectedId;
    final String fallback = entity is NfcEntity
        ? entity.nfcUid ?? entity.id
        : entity.id;
    return ListTile(
      key: ValueKey<String>('picker-$_kindKey-${entity.id}'),
      selected: selected,
      leading: EntityKindIcon(entity.kind),
      title: Text(
        entity.displayNameOr(fallback),
        style: selected ? selectedStyle : null,
      ),
      subtitle: _isBox && liveAnchorId == null && entity is Box
          ? Text(_anchorOf(store, entity, l10n))
          : null,
      onTap: () => Navigator.of(context).pop(PickerResult.selected(entity.id)),
      onLongPress: widget.onOpenEntity == null ? null : () => _showMenu(entity),
    );
  }
}

/// Закреплённая строка контекста выборщика: для какого якоря выбираем соседа.
class _PickerContext extends StatelessWidget {
  const _PickerContext({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        key: const ValueKey<String>('picker-context'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.hub_outlined, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _PickerMenuAction { openCard }

/// Нижнее меню сущности в выборщике. Пока в нём только «Открыть карточку».
Future<bool> _showOpenCardMenu(BuildContext context) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final _PickerMenuAction? action =
      await showModalBottomSheet<_PickerMenuAction>(
        context: context,
        builder: (BuildContext context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.article_outlined),
                title: Text(l10n.entityOpenCard),
                onTap: () => Navigator.pop(context, _PickerMenuAction.openCard),
              ),
            ],
          ),
        ),
      );
  return action == _PickerMenuAction.openCard;
}

String _fold(String value) => value.toLowerCase().replaceAll('ё', 'е');

String _anchorOf(CatalogStore store, Box box, AppLocalizations l10n) {
  final Anchor? anchor = box.anchorId == null
      ? null
      : store.anchorById(box.anchorId!);
  return anchor?.name ?? l10n.entityNoAnchor;
}
