import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:katalogizator/application/scan/scan_outcome.dart';
import 'package:katalogizator/features/catalog/search_heat_signal.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

void main() {
  test('цвета и заполнение индикатора теплоты', () {
    expect(kSearchHeatOverlayDuration, const Duration(milliseconds: 1500));
    final Map<SearchHeat, (Color, int)> expected = <SearchHeat, (Color, int)>{
      SearchHeat.bingo: (Colors.green, 3),
      SearchHeat.hot: (Colors.orange, 2),
      SearchHeat.warm: (Colors.amber, 1),
      SearchHeat.cold: (Colors.blue, 0),
      SearchHeat.miss: (Colors.grey, 0),
    };
    for (final MapEntry<SearchHeat, (Color, int)> pair in expected.entries) {
      expect(searchHeatColor(pair.key), pair.value.$1, reason: '${pair.key}');
      expect(searchHeatBars(pair.key), pair.value.$2, reason: '${pair.key}');
    }
  });

  for (final SearchHeat heat in SearchHeat.values) {
    testWidgets('индикатор теплоты: ${heat.name}', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SearchHeatOverlay(heat: heat)),
        ),
      );
      await tester.pumpAndSettle();

      final Finder overlay = find.byKey(
        const ValueKey<String>('search-heat-overlay'),
      );
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(overlay),
      );
      final Color color = searchHeatColor(heat);
      final int filled = searchHeatBars(heat);

      expect(overlay, findsOneWidget);
      expect(
        find.descendant(
          of: overlay,
          matching: find.text(searchHeatLabel(l10n, heat)),
        ),
        findsOneWidget,
      );
      final Text label = tester.widget<Text>(
        find.byKey(const ValueKey<String>('search-heat-label')),
      );
      expect(label.style?.color, color);

      for (int i = 0; i < kSearchHeatBarCount; i++) {
        final Container bar = tester.widget<Container>(
          find.byKey(ValueKey<String>('search-heat-bar-$i')),
        );
        final BoxDecoration decoration = bar.decoration! as BoxDecoration;
        expect(
          decoration.color,
          i < filled ? color : color.withValues(alpha: 0.25),
          reason: 'полоса $i для ${heat.name}',
        );
      }
    });
  }
}
