import 'package:material_ui/material_ui.dart';

import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/entity.dart';
import '../../application/scan/scan_outcome.dart';
import '../../l10n/app_localizations.dart';
import 'entity_icons.dart';

/// Строка поля карточки: подпись, значение и быстрые действия NFC и выбора.
class EntityQuickField extends StatelessWidget {
  const EntityQuickField({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.nfcKey,
    required this.pickKey,
    required this.nfcTooltip,
    required this.pickTooltip,
    required this.onNfc,
    required this.onPick,
    this.nfcActive = false,
    this.onOpen,
  });

  final IconData icon;
  final String label;
  final String value;
  final Key nfcKey;
  final Key pickKey;
  final String nfcTooltip;
  final String pickTooltip;
  final VoidCallback? onNfc;
  final VoidCallback? onPick;
  final bool nfcActive;

  /// Открыть карточку связанной сущности. `null` — поле пустое.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final Widget valueText = onOpen == null
        ? Text(value)
        : Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
            ],
          );
    return ListTile(
      onTap: onOpen ?? onPick,
      onLongPress: onOpen ?? onPick,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          valueText,
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            key: nfcKey,
            tooltip: nfcTooltip,
            onPressed: onNfc,
            icon: Icon(Icons.nfc, color: nfcActive ? colors.primary : null),
          ),
          IconButton(
            key: pickKey,
            tooltip: pickTooltip,
            onPressed: onPick,
            icon: const Icon(Icons.search),
          ),
        ],
      ),
    );
  }
}

/// Строка журнала поиска: пиктограмма, название или UID, вердикт и время.
class EntitySearchJournalRow extends StatelessWidget {
  const EntitySearchJournalRow({
    super.key,
    required this.entry,
    required this.l10n,
  });

  final SearchScanOutcome entry;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final Entity? scanned = entry.scanned;
    final String name = scanned == null
        ? l10n.searchUnknownTag
        : scanned.displayNameOr(entry.uid);
    final Widget icon = scanned == null
        ? const Icon(Icons.help_outline, size: 18)
        : EntityKindIcon(scanned.kind, size: 18);
    final String verdict;
    final Color color;
    switch (entry.heat) {
      case SearchHeat.bingo:
        verdict = l10n.searchBingo;
        color = Colors.green;
      case SearchHeat.hot:
        verdict = l10n.searchHot;
        color = Colors.orange;
      case SearchHeat.warm:
        verdict = l10n.searchWarm;
        color = Colors.amber;
      case SearchHeat.cold:
        verdict = l10n.searchCold;
        color = Colors.blue;
      case SearchHeat.miss:
        verdict = l10n.searchMiss;
        color = Colors.grey;
    }
    final String clock = _formatClock(entry.time);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          icon,
          const SizedBox(width: 6),
          Expanded(child: Text(name, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          Text(
            verdict,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 8),
          Text(clock, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Строка журнала поиска для повторного скана: метка принята, но не применена.
class EntityRepeatJournalRow extends StatelessWidget {
  const EntityRepeatJournalRow({
    super.key,
    required this.entry,
    required this.l10n,
  });

  final RepeatScanOutcome entry;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final Entity? scanned = entry.scanned;
    final String name = scanned?.displayNameOr(entry.uid) ?? entry.uid;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          const Icon(Icons.replay, size: 18),
          const SizedBox(width: 6),
          Expanded(child: Text(name, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          Text(
            l10n.scanRepeat,
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _formatClock(entry.time),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

String _formatClock(DateTime time) {
  return '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}:'
      '${time.second.toString().padLeft(2, '0')}';
}

/// Якорь: сколько у него соседей и какие. Тап по строке открывает экран
/// соседей для добавления, определения и удаления.
class EntityAnchorNeighbors extends StatelessWidget {
  const EntityAnchorNeighbors({
    super.key,
    required this.anchor,
    required this.store,
    required this.onTap,
  });

  final Anchor anchor;
  final CatalogStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<Anchor> neighbors = store.neighborsOf(anchor.id);
    return ListTile(
      key: const ValueKey<String>('anchor-neighbors-row'),
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.hub_outlined),
      title: Text(l10n.anchorNeighbors(neighbors.length)),
      subtitle: neighbors.isEmpty
          ? null
          : Text(neighbors.map((Anchor a) => a.name).join(' · ')),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
