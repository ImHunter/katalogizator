import 'package:material_ui/material_ui.dart';

import '../../application/scan/scan_outcome.dart';
import '../../l10n/app_localizations.dart';

/// Сколько времени на экране висит индикатор вердикта поиска.
const Duration kSearchHeatOverlayDuration = Duration(milliseconds: 1500);

/// Число полос в индикаторе теплоты.
const int kSearchHeatBarCount = 3;

/// Цвет вердикта поиска: один и тот же в журнале и в индикаторе.
Color searchHeatColor(SearchHeat heat) {
  return switch (heat) {
    SearchHeat.bingo => Colors.green,
    SearchHeat.hot => Colors.orange,
    SearchHeat.warm => Colors.amber,
    SearchHeat.cold => Colors.blue,
    SearchHeat.miss => Colors.grey,
  };
}

/// Сколько полос заполнено: тепло — одна, горячо — две, бинго — все.
int searchHeatBars(SearchHeat heat) {
  return switch (heat) {
    SearchHeat.bingo => kSearchHeatBarCount,
    SearchHeat.hot => 2,
    SearchHeat.warm => 1,
    SearchHeat.cold || SearchHeat.miss => 0,
  };
}

String searchHeatLabel(AppLocalizations l10n, SearchHeat heat) {
  return switch (heat) {
    SearchHeat.bingo => l10n.searchBingo,
    SearchHeat.hot => l10n.searchHot,
    SearchHeat.warm => l10n.searchWarm,
    SearchHeat.cold => l10n.searchCold,
    SearchHeat.miss => l10n.searchMiss,
  };
}

/// Кратковременный индикатор вердикта поиска поверх карточки.
///
/// Три полосы как у уровня мобильного сигнала: «Тепло» заполняет первую,
/// «Горячо» — первые две, «Бинго» — все. У «Холодно» и «Промаха» полосы
/// пустые; вердикт различается цветом и подписью.
class SearchHeatOverlay extends StatelessWidget {
  const SearchHeatOverlay({super.key, required this.heat});

  final SearchHeat heat;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Color color = searchHeatColor(heat);
    final int filled = searchHeatBars(heat);
    final String label = searchHeatLabel(l10n, heat);
    return Semantics(
      liveRegion: true,
      label: label,
      excludeSemantics: true,
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.35),
        child: Center(
          child: Material(
            key: const ValueKey<String>('search-heat-overlay'),
            color: const Color(0xE6222222),
            elevation: 8,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      for (int i = 0; i < kSearchHeatBarCount; i++) ...<Widget>[
                        if (i > 0) const SizedBox(width: 6),
                        _HeatBar(index: i, color: color, filled: i < filled),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    label,
                    key: const ValueKey<String>('search-heat-label'),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Одна полоса индикатора: заполненная яркая, пустая — приглушённая.
class _HeatBar extends StatelessWidget {
  const _HeatBar({
    required this.index,
    required this.color,
    required this.filled,
  });

  final int index;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey<String>('search-heat-bar-$index'),
      width: 10,
      height: 18 + index * 12,
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(5),
      ),
    );
  }
}
