import 'package:material_ui/material_ui.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/data/photo_service.dart';
import 'package:katalogizator/features/catalog/catalog_view.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

import '../l10n/proto_localizations.dart';
import 'entity_page.dart';
import 'tags_page.dart';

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
  late final CatalogController _controller =
      CatalogController(scope: widget.initialScope);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openEntity(Entity entity) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EntityPage(
          entityId: entity.id,
          photoService: widget.photoService,
        ),
      ),
    );
  }

  Future<void> _createItem(CatalogPreset preset) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EntityPage(
          preset: preset,
          photoService: widget.photoService,
        ),
      ),
    );
  }

  void _openTags() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const TagsPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ProtoLocalizations proto = ProtoLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.catalogTitle),
        actions: <Widget>[
          PopupMenuButton<void>(
            itemBuilder: (BuildContext context) => <PopupMenuEntry<void>>[
              PopupMenuItem<void>(
                onTap: _openTags,
                child: Text(proto.tagMenu),
              ),
            ],
          ),
        ],
      ),
      body: CatalogView(
        controller: _controller,
        onItemTap: _openEntity,
        onOpenEntity: _openEntity,
        onCreate: _createItem,
      ),
    );
  }
}
