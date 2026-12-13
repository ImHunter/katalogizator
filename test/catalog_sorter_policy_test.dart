import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/item_sorter.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/features/catalog/catalog_view.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

/// Порядок названий вещей в дереве виджета.
List<String> _visibleNames(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((Text text) => text.data)
    .whereType<String>()
    .toList();

void main() {
  late CatalogStore store;
  late CatalogController controller;

  setUp(() {
    final DateTime moment = DateTime(2026);
    final Anchor anchor = Anchor(
      id: 'a1',
      name: 'Отсек',
      nfcUid: 'A-1',
      createdAt: moment,
      updatedAt: moment,
    );
    final Box box = Box(
      id: 'b1',
      name: 'Коробка',
      nfcUid: 'B-1',
      anchorId: anchor.id,
      createdAt: moment,
      updatedAt: moment,
    );
    store = CatalogStore(
      anchors: <Anchor>[anchor],
      boxes: <Box>[box],
      items: <Item>[
        // «Абрикос» старее, «Банан» новее: алфавит и дата дают разный порядок.
        Item(
          id: 'i1',
          name: 'Абрикос',
          boxId: box.id,
          createdAt: moment,
          updatedAt: DateTime(2026, 1, 1),
        ),
        Item(
          id: 'i2',
          name: 'Банан',
          boxId: box.id,
          createdAt: moment,
          updatedAt: DateTime(2026, 5, 1),
        ),
      ],
    );
    controller = CatalogController();
  });

  Widget wrap() {
    return MultiProvider(
      providers: <ChangeNotifierProvider<CatalogStore>>[
        ChangeNotifierProvider<CatalogStore>.value(value: store),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: CatalogView(
            controller: controller,
            sorter: const UpdatedItemSorter(),
          ),
        ),
      ),
    );
  }

  testWidgets('без строки сортировщик не применяется — алфавит',
      (WidgetTester tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    final List<String> names = _visibleNames(tester);
    expect(
      names.indexOf('Абрикос') < names.indexOf('Банан'),
      isTrue,
      reason: 'без запроса порядок алфавитный',
    );
  });

  testWidgets('со строкой порядок задаёт сортировщик',
      (WidgetTester tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'а');
    await tester.pumpAndSettle();

    final List<String> names = _visibleNames(tester);
    expect(
      names.indexOf('Банан') < names.indexOf('Абрикос'),
      isTrue,
      reason: 'с запросом свежие выше — так решил сортировщик',
    );
  });
}
