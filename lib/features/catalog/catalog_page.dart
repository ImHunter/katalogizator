import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_settings.dart';
import '../../core/settings/settings_storage.dart';
import '../../data/models/entity.dart';
import '../../data/models/item.dart';
import '../../data/photo_service.dart';
import '../../l10n/app_localizations.dart';
import '../settings/settings_page.dart';
import 'catalog_view.dart';
import 'entity_page.dart';

/// Экран каталога. Главный экран открывает его без фильтра, карточки коробки
/// и якоря — с фильтром по этой сущности.
class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key, this.initialScope = const CatalogScope.all()});

  /// Что показать при открытии: всё, один якорь или одна коробка.
  final CatalogScope initialScope;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

enum _MenuAction { settings, about }

class _CatalogPageState extends State<CatalogPage> {
  late final CatalogController _controller = CatalogController(
    scope: widget.initialScope,
  );
  final PhotoService _photoService = PhotoService();

  /// Текущий режим хранения фото — из настроек.
  PhotoStorageMode get _storageMode =>
      context.read<AppSettings>().photoStorage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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

  Future<void> _createItem(CatalogPreset preset) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EntityPage(
          preset: preset,
          photoService: _photoService,
          storageMode: _storageMode,
        ),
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
