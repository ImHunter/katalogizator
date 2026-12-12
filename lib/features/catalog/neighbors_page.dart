import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../l10n/app_localizations.dart';
import 'entity_page.dart';

/// Список соседей якоря.
///
/// Пока только просмотр и переход в карточку соседа. Что ещё должен уметь
/// список — в открытых вопросах концепции.
class NeighborsPage extends StatelessWidget {
  const NeighborsPage({super.key, required this.anchorId});

  final String anchorId;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final Anchor? anchor = store.anchorById(anchorId);
    final List<Anchor> neighbors =
        anchor == null ? const <Anchor>[] : store.neighborsOf(anchorId);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.entityNeighbors)),
      body: neighbors.isEmpty
          ? Center(child: Text(l10n.neighborsEmpty))
          : ListView.builder(
              itemCount: neighbors.length,
              itemBuilder: (BuildContext context, int index) {
                final Anchor neighbor = neighbors[index];
                return ListTile(
                  leading: const Icon(Icons.hub_outlined),
                  title: Text(neighbor.name),
                  subtitle: Text(neighbor.nfcUid),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => EntityPage(entityId: neighbor.id),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
