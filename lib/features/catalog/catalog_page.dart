import 'package:material_ui/material_ui.dart';

import '../../data/models/entity.dart';
import '../../data/models/item.dart';
import '../../l10n/app_localizations.dart';
import '../settings/settings_page.dart';
import 'catalog_view.dart';
import 'entity_page.dart';
import 'item_card_page.dart';

/// Главный экран: виджет каталога в режиме «Показать всё» и меню приложения.
class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

enum _MenuAction { settings, about }

class _CatalogPageState extends State<CatalogPage> {
  final CatalogController _controller = CatalogController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openItem(Item item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ItemCardPage(itemId: item.id),
      ),
    );
  }

  Future<void> _openEntity(Entity entity) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => entity.kind == EntityKind.item
            ? ItemCardPage(itemId: entity.id)
            : EntityPage(entityId: entity.id),
      ),
    );
  }

  Future<void> _createItem(CatalogPreset preset) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ItemCardPage(preset: preset),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
    );
  }

  void _showAbout() {
    final AppLocalizations l10n = AppLocalizations.of(context);
    showAboutDialog(
      context: context,
      applicationName: l10n.appTitle,
      applicationVersion: kAppVersion,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.catalogTitle),
        actions: <Widget>[
          PopupMenuButton<_MenuAction>(
            onSelected: (_MenuAction action) {
              switch (action) {
                case _MenuAction.settings:
                  _openSettings();
                case _MenuAction.about:
                  _showAbout();
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<_MenuAction>>[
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
      ),
      body: CatalogView(
        controller: _controller,
        onItemTap: _openItem,
        onOpenEntity: _openEntity,
        onCreate: _createItem,
      ),
    );
  }
}
