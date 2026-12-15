import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/catalog_tree.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/features/catalog/catalog_view.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

Widget _wrap(CatalogStore store, {EntityKind depth = EntityKind.item}) {
  return ChangeNotifierProvider<CatalogStore>.value(
    value: store,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: CatalogView(depth: depth, showCreateButton: false)),
    ),
  );
}

void main() {
  late CatalogStore store;

  setUp(() {
    store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'Якорь', nfcUid: 'A-1');
    final Box box = store.addBox(
      name: 'Коробка',
      nfcUid: 'B-1',
      anchorId: anchor.id,
    );
    store.addItem(name: 'Кроссовки', boxId: box.id);
    final Box unbound = store.addBox(name: 'Безхозная', nfcUid: 'B-2');
    store.addItem(name: 'Сапоги', boxId: unbound.id);
  });

  test('глубина Коробка оставляет якоря и коробки без вещей', () {
    final CatalogTree tree = store.catalogTree(depth: EntityKind.box);

    expect(tree.anchors.map((AnchorNode node) => node.anchor?.name), <String?>[
      'Якорь',
      null,
    ]);
    expect(tree.anchors.first.boxes.single.box?.name, 'Коробка');
    expect(tree.anchors.first.boxes.single.items, isEmpty);
    expect(tree.anchors.last.boxes.single.box?.name, 'Безхозная');
    expect(tree.anchors.last.boxes.single.items, isEmpty);
  });

  test('глубина Якорь оставляет только якоря', () {
    final CatalogTree tree = store.catalogTree(depth: EntityKind.anchor);

    expect(tree.anchors.map((AnchorNode node) => node.anchor?.name), <String?>[
      'Якорь',
    ]);
    expect(tree.anchors.single.boxes, isEmpty);
  });

  testWidgets('по умолчанию каталог показывает всю глубину', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store));
    await tester.pumpAndSettle();

    expect(find.text('Якорь'), findsOneWidget);
    expect(find.text('Коробка'), findsOneWidget);
    expect(find.text('Кроссовки'), findsOneWidget);
  });

  testWidgets('глубина Коробка скрывает вещи', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(store, depth: EntityKind.box));
    await tester.pumpAndSettle();

    expect(find.text('Якорь'), findsOneWidget);
    expect(find.text('Коробка'), findsOneWidget);
    expect(find.text('Кроссовки'), findsNothing);
  });

  testWidgets('глубина Якорь скрывает коробки и вещи', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, depth: EntityKind.anchor));
    await tester.pumpAndSettle();

    expect(find.text('Якорь'), findsOneWidget);
    expect(find.text('Коробка'), findsNothing);
    expect(find.text('Кроссовки'), findsNothing);
  });
}
