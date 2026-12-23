import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_settings.dart';
import '../../core/base_screen.dart';
import '../../core/settings/settings_storage.dart';
import '../../core/storage/app_storage.dart';
import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../data/models/item.dart';
import '../../data/photo_service.dart';
import '../../l10n/app_localizations.dart';
import '../settings/privacy_policy_page.dart';
import '../settings/settings_page.dart';
import 'catalog_view.dart';
import 'entity_icons.dart';
import 'entity_page.dart';
import 'new_entity_flow.dart';
import 'tags_page.dart';

/// Экран каталога. Главный экран открывает его без фильтра, карточки коробки
/// и якоря — с фильтром по этой сущности.
class CatalogPage extends StatefulWidget {
  const CatalogPage({
    super.key,
    this.initialScope = const CatalogScope.all(),
    this.depth = EntityKind.item,
  });

  /// Что показать при открытии: всё, один якорь или одна коробка.
  final CatalogScope initialScope;

  /// До какого уровня выводить каталог и какую сущность создаёт «+».
  final EntityKind depth;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

enum _MenuAction { tags, settings, about }

class _CatalogPageState extends State<CatalogPage> {
  late final CatalogController _controller = CatalogController(
    scope: widget.initialScope,
  );
  late final PhotoService _photoService = PhotoService(
    dataRoot: context.read<AppStorage>().root,
  );

  /// Текущий режим хранения фото — из настроек.
  PhotoStorageMode get _storageMode => context.read<AppSettings>().photoStorage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openCatalog(Entity entity) async {
    final CatalogScope scope = entity is Anchor
        ? CatalogScope.anchor(entity.id)
        : CatalogScope.box(entity.id);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => CatalogPage(initialScope: scope)),
    );
  }

  Future<void> _openItem(Item item) async {
    await _openEntity(item);
  }

  Future<void> _openEntity(Entity entity) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EntityPage(
          entityId: entity.id,
          photoService: _photoService,
          storageMode: _storageMode,
        ),
      ),
    );
  }

  Future<void> _create(CatalogCreateRequest request) async {
    final Entity? created = await createEntityWithDialog(
      context,
      kind: request.kind,
      anchorId: request.preset.anchorId,
      boxId: request.preset.boxId,
    );
    if (!mounted || created == null) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EntityPage(
          entityId: created.id,
          photoService: _photoService,
          storageMode: _storageMode,
        ),
      ),
    );
  }

  void _openTags() {
    Navigator.of(context)
        .push<void>(MaterialPageRoute<void>(builder: (_) => const TagsPage()));
  }

  void _openSettings() {
    Navigator.of(
      context,
    ).push<void>(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));
  }

  void _showAbout() {
    final AppLocalizations l10n = AppLocalizations.of(context);
    showAboutDialog(
      context: context,
      applicationName: l10n.appTitle,
      applicationVersion: kAppVersion,
      children: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(builder: (_) => const PrivacyPolicyPage()),
          ),
          child: Text(l10n.privacyPolicyTitle),
        ),
      ],
    );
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

        return BaseScreen(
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
                    if (box != null || anchor != null)
                      Text(
                        box != null ? l10n.catalogOfBox : l10n.catalogOfAnchor,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          actions: <Widget>[
            PopupMenuButton<_MenuAction>(
              onSelected: (_MenuAction action) {
                switch (action) {
                  case _MenuAction.tags:
                    _openTags();
                  case _MenuAction.settings:
                    _openSettings();
                  case _MenuAction.about:
                    _showAbout();
                }
              },
              itemBuilder: (BuildContext context) =>
                  <PopupMenuEntry<_MenuAction>>[
                    PopupMenuItem<_MenuAction>(
                      value: _MenuAction.tags,
                      child: Text(l10n.tagsTitle),
                    ),
                    PopupMenuItem<_MenuAction>(
                      value: _MenuAction.settings,
                      child: Text(l10n.settingsTitle),
                    ),
                    PopupMenuItem<_MenuAction>(
                      value: _MenuAction.about,
                      child: Text(l10n.aboutSection),
                    ),
                  ],
            ),
          ],
          body: CatalogView(
            controller: _controller,
            depth: widget.depth,
            onItemTap: _openItem,
            onOpenEntity: _openEntity,
            onOpenCatalog: _openCatalog,
            onCreate: _create,
          ),
        );
      },
    );
  }
}
