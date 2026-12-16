import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/base_screen.dart';
import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../l10n/app_localizations.dart';
import 'entity_icons.dart';

/// Результат выбора в выборщике коробки или якоря.
///
/// [PickerResult.cleared] — пользователь выбрал «Без коробки» / «Без якоря».
@immutable
class PickerResult {
  const PickerResult.selected(String this.id) : cleared = false;

  const PickerResult.cleared() : id = null, cleared = true;

  final String? id;
  final bool cleared;
}

/// Выбор коробки из карточки вещи.
///
/// Если [anchorId] задан, показываются только коробки этого якоря. Иначе —
/// все коробки. В конце списка всегда есть «Без коробки» (FR-166).
///
/// Длинный тап по коробке открывает меню «Открыть карточку» (FR-170).
/// Открытая из меню коробка остаётся в списке до конца выбора, даже если
/// перестала подходить под фильтр или поиск.
class BoxPickerPage extends StatefulWidget {
  const BoxPickerPage({super.key, this.anchorId, required this.onOpenBox});

  final String? anchorId;
  final Future<void> Function(Box box) onOpenBox;

  @override
  State<BoxPickerPage> createState() => _BoxPickerPageState();
}

class _BoxPickerPageState extends State<BoxPickerPage> {
  final TextEditingController _search = TextEditingController();
  final Set<String> _keptBoxIds = <String>{};
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _createBox() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? name = await showDialog<String>(
      context: context,
      builder: (_) =>
          _NameDialog(title: l10n.newBoxTitle, label: l10n.nameLabel),
    );
    if (!mounted || name == null) {
      return;
    }
    final CatalogStore store = context.read<CatalogStore>();
    final String? anchorId = _liveAnchorId(store);
    final Box created = store.addBox(name: name, anchorId: anchorId);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(PickerResult.selected(created.id));
  }

  String? _liveAnchorId(CatalogStore store) {
    final String? anchorId = widget.anchorId;
    return anchorId != null && store.anchorById(anchorId) != null
        ? anchorId
        : null;
  }

  Future<void> _showMenu(Box box) async {
    final bool open = await _showOpenCardMenu(context);
    if (!open || !mounted) {
      return;
    }
    setState(() => _keptBoxIds.add(box.id));
    await widget.onOpenBox(box);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final String? anchorId = _liveAnchorId(store);
    final String query = _fold(_query.trim());
    final List<Box> boxes = store.boxes.where((Box box) {
      if (_keptBoxIds.contains(box.id)) {
        return true;
      }
      final bool matchesAnchor = anchorId == null || box.anchorId == anchorId;
      final bool matchesQuery =
          query.isEmpty || _fold(box.name).contains(query);
      return matchesAnchor && matchesQuery;
    }).toList()..sort((Box a, Box b) => _fold(a.name).compareTo(_fold(b.name)));

    return BaseScreen(
      nfcActive: false,
      title: Text(l10n.pickBoxTitle),
      body: Stack(
        children: <Widget>[
          Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: TextField(
                  key: const ValueKey<String>('picker-box-search'),
                  controller: _search,
                  onChanged: (String value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: l10n.pickBoxSearchHint,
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
                    if (boxes.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          query.isNotEmpty || anchorId != null
                              ? l10n.catalogNoResults
                              : l10n.catalogEmptyHintBox,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    for (final Box box in boxes)
                      ListTile(
                        key: ValueKey<String>('picker-box-${box.id}'),
                        leading: Icon(entityKindIcon(box.kind)),
                        title: Text(_labelOf(box.name, box.nfcUid, box.id)),
                        subtitle: anchorId == null
                            ? Text(_anchorOf(store, box, l10n))
                            : null,
                        onTap: () =>
                            Navigator.of(context)
                                .pop(PickerResult.selected(box.id)),
                        onLongPress: () => _showMenu(box),
                      ),
                    ListTile(
                      key: const ValueKey<String>('picker-clear-box'),
                      leading: const Icon(Icons.link_off),
                      title: Text(l10n.catalogWithoutBox),
                      onTap: () =>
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
              key: const ValueKey<String>('picker-add-box'),
              heroTag: 'picker-add-box',
              tooltip: l10n.addBox,
              onPressed: _createBox,
              child: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }
}

/// Выбор якоря из карточки вещи или коробки.
///
/// В конце списка — «Без якоря». Для вещи в коробке этот пункт недоступен
/// (FR-167). Длинный тап по якорю открывает меню «Открыть карточку»
/// (FR-170); открытый якорь остаётся в списке до конца выбора.
class AnchorPickerPage extends StatefulWidget {
  const AnchorPickerPage({
    super.key,
    this.disableClear = false,
    required this.onOpenAnchor,
  });

  final bool disableClear;
  final Future<void> Function(Anchor anchor) onOpenAnchor;

  @override
  State<AnchorPickerPage> createState() => _AnchorPickerPageState();
}

class _AnchorPickerPageState extends State<AnchorPickerPage> {
  final TextEditingController _search = TextEditingController();
  final Set<String> _keptAnchorIds = <String>{};
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _createAnchor() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? name = await showDialog<String>(
      context: context,
      builder: (_) =>
          _NameDialog(title: l10n.newAnchorTitle, label: l10n.nameLabel),
    );
    if (!mounted || name == null) {
      return;
    }
    final Anchor created = context.read<CatalogStore>().addAnchor(name: name);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(PickerResult.selected(created.id));
  }

  Future<void> _showMenu(Anchor anchor) async {
    final bool open = await _showOpenCardMenu(context);
    if (!open || !mounted) {
      return;
    }
    setState(() => _keptAnchorIds.add(anchor.id));
    await widget.onOpenAnchor(anchor);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final String query = _fold(_query.trim());
    final List<Anchor> anchors =
        store.anchors
            .where(
              (Anchor anchor) =>
                  _keptAnchorIds.contains(anchor.id) ||
                  query.isEmpty ||
                  _fold(anchor.name).contains(query),
            )
            .toList()
          ..sort(
            (Anchor a, Anchor b) => _fold(a.name).compareTo(_fold(b.name)),
          );

    return BaseScreen(
      nfcActive: false,
      title: Text(l10n.pickAnchorTitle),
      body: Stack(
        children: <Widget>[
          Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: TextField(
                  key: const ValueKey<String>('picker-anchor-search'),
                  controller: _search,
                  onChanged: (String value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: l10n.pickAnchorSearchHint,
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
                    if (anchors.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          query.isNotEmpty
                              ? l10n.catalogNoResults
                              : l10n.catalogEmptyHintAnchor,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    for (final Anchor anchor in anchors)
                      ListTile(
                        key: ValueKey<String>('picker-anchor-${anchor.id}'),
                        leading: Icon(entityKindIcon(anchor.kind)),
                        title: Text(
                          _labelOf(anchor.name, anchor.nfcUid, anchor.id),
                        ),
                        onTap: () =>
                            Navigator.of(context)
                                .pop(PickerResult.selected(anchor.id)),
                        onLongPress: () => _showMenu(anchor),
                      ),
                    ListTile(
                      key: const ValueKey<String>('picker-clear-anchor'),
                      enabled: !widget.disableClear,
                      leading: const Icon(Icons.link_off),
                      title: Text(l10n.catalogWithoutAnchor),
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
              key: const ValueKey<String>('picker-add-anchor'),
              heroTag: 'picker-add-anchor',
              tooltip: l10n.addAnchor,
              onPressed: _createAnchor,
              child: const Icon(Icons.add),
            ),
          ),
        ],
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

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.label});

  final String title;
  final String label;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final TextEditingController _text = TextEditingController();
  String _value = '';

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final String name = _value.trim();
    if (name.isEmpty) {
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _text,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onChanged: (String value) => setState(() => _value = value),
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: widget.label,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _value.trim().isEmpty ? null : _submit,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

String _fold(String value) => value.toLowerCase().replaceAll('ё', 'е');

String _labelOf(String name, String? nfcUid, String id) {
  final String trimmed = name.trim();
  if (trimmed.isNotEmpty) {
    return trimmed;
  }
  return nfcUid ?? id;
}

String _anchorOf(CatalogStore store, Box box, AppLocalizations l10n) {
  final Anchor? anchor = box.anchorId == null
      ? null
      : store.anchorById(box.anchorId!);
  return anchor?.name ?? l10n.entityNoAnchor;
}
