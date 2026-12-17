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

Widget _wrap(
  CatalogStore store, {
  EntityKind depth = EntityKind.item,
  ValueChanged<CatalogCreateRequest>? onCreate,
}) {
  return ChangeNotifierProvider<CatalogStore>.value(
    value: store,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: CatalogView(
          depth: depth,
          showCreateButton: onCreate != null,
          onCreate: onCreate,
        ),
      ),
    ),
  );
}

void main() {
  late CatalogStore store;

  setUp(() {
    store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'Якорь', nfcUid: 'A-1');
    store.addAnchor(name: 'Якорь 2', nfcUid: 'A-2');
    final Box box = store.addBox(
      name: 'Коробка',
      nfcUid: 'B-1',
      anchorId: anchor.id,
    );
    store.addItem(name: 'Кроссовки', boxId: box.id);
    store.addBox(name: 'Пустая коробка', nfcUid: 'B-3', anchorId: anchor.id);
    final Box unbound = store.addBox(name: 'Безхозная', nfcUid: 'B-2');
    store.addItem(name: 'Сапоги', boxId: unbound.id);
    // Коробка без NFC-метки и без вещей: в обычном каталоге скрыта.
    store.addBox(name: 'Коробка без метки');
  });

  test('глубина Коробка выводит все якоря и коробки без вещей', () {
    final CatalogTree tree = store.catalogTree(depth: EntityKind.box);

    expect(tree.anchors.map((AnchorNode node) => node.anchor?.name), <String?>[
      'Якорь',
      'Якорь 2',
      null,
    ]);
    expect(
      tree.anchors.first.boxes.map((BoxNode node) => node.box?.name),
      <String?>['Коробка', 'Пустая коробка'],
    );
    expect(tree.anchors.first.boxes.first.items, isEmpty);
    expect(tree.anchors[1].boxes, isEmpty);
    expect(
      tree.anchors.last.boxes.map((BoxNode node) => node.box?.name),
      <String?>['Безхозная', 'Коробка без метки'],
    );
    expect(tree.anchors.last.boxes.first.items, isEmpty);
  });

  test('глубина Якорь выводит только все якоря', () {
    final CatalogTree tree = store.catalogTree(depth: EntityKind.anchor);

    expect(tree.anchors.map((AnchorNode node) => node.anchor?.name), <String?>[
      'Якорь',
      'Якорь 2',
    ]);
    expect(tree.anchors.every((AnchorNode node) => node.boxes.isEmpty), isTrue);
  });

  testWidgets('по умолчанию каталог показывает пустые якоря и коробки', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store));
    await tester.pumpAndSettle();

    expect(find.text('Якорь'), findsOneWidget);
    expect(find.text('Якорь 2'), findsOneWidget);
    expect(find.text('Коробка'), findsOneWidget);
    expect(find.text('Кроссовки'), findsOneWidget);
    expect(find.text('Пустая коробка'), findsOneWidget);

    await tester.tap(find.text('No anchor'));
    await tester.pumpAndSettle();
    expect(find.text('Коробка без метки'), findsOneWidget);
  });

  testWidgets('глубина Коробка скрывает вещи, но показывает пустые коробки', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, depth: EntityKind.box));
    await tester.pumpAndSettle();

    expect(find.text('Якорь'), findsOneWidget);
    expect(find.text('Якорь 2'), findsOneWidget);
    expect(find.text('Коробка'), findsOneWidget);
    expect(find.text('Пустая коробка'), findsOneWidget);
    expect(find.text('Кроссовки'), findsNothing);
  });

  testWidgets('глубина Якорь скрывает коробки и вещи', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, depth: EntityKind.anchor));
    await tester.pumpAndSettle();

    expect(find.text('Якорь'), findsOneWidget);
    expect(find.text('Якорь 2'), findsOneWidget);
    expect(find.text('Коробка'), findsNothing);
    expect(find.text('Кроссовки'), findsNothing);
  });

  testWidgets('«+» создаёт сущность вида, равного глубине', (
    WidgetTester tester,
  ) async {
    final List<CatalogCreateRequest> requests = <CatalogCreateRequest>[];
    for (final EntityKind depth in EntityKind.values) {
      await tester.pumpWidget(
        _wrap(store, depth: depth, onCreate: requests.add),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
    }

    expect(
      requests.map((CatalogCreateRequest request) => request.kind),
      <EntityKind>[EntityKind.item, EntityKind.box, EntityKind.anchor],
    );
  });
}
