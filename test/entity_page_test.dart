import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/nfc/scan_controller.dart';
import 'package:katalogizator/features/catalog/entity_page.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

import 'support/fake_nfc_scanner.dart';

Widget _wrap(CatalogStore store, Widget child) {
  final ScanController scan = ScanController(
    scanner: FakeNfcScanner(),
    store: store,
  );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CatalogStore>.value(value: store),
      ChangeNotifierProvider<ScanController>.value(value: scan),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  late CatalogStore store;
  late Anchor anchor;
  late Box box;

  setUp(() {
    store = CatalogStore();
    anchor = store.addAnchor(name: 'Левый отсек', nfcUid: 'A-1');
    box = store.addBox(
      name: 'Зимняя обувь',
      nfcUid: 'B-1',
      anchorId: anchor.id,
    );
    store.addItem(name: 'Кроссовки', boxId: box.id);
  });

  testWidgets('в карточке коробки: каталог, «Сделать якорем» и удаление', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: box.id)));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('nfc-status-strip')),
      findsOneWidget,
    );
    expect(find.text('Open catalog'), findsOneWidget);
    expect(find.text('Make anchor'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Make box'), findsNothing);
  });

  testWidgets('у якоря в карточке «Сделать якорем» нет', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: anchor.id)));
    await tester.pumpAndSettle();

    expect(find.text('Make anchor'), findsNothing);
    expect(find.text('Make box'), findsOneWidget);
  });

  testWidgets('кнопка «Каталог» открывает каталог этой коробки', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: box.id)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open catalog'));
    await tester.pumpAndSettle();

    // В шапке видно, что открыт каталог именно этой коробки.
    expect(find.text('Зимняя обувь'), findsWidgets);
    expect(find.text('Box catalog'), findsOneWidget);
    expect(
      tester
          .widget<Icon>(
            find.byKey(const ValueKey<String>('catalog-scope-icon')),
          )
          .icon,
      Icons.inventory_2_outlined,
    );
    expect(find.text('Кроссовки'), findsOneWidget);
  });

  testWidgets('у якоря есть и «Каталог», и «Сделать коробкой»', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: anchor.id)));
    await tester.pumpAndSettle();

    expect(find.text('Open catalog'), findsOneWidget);
    expect(find.text('Make box'), findsOneWidget);
  });

  testWidgets('у вещи нет «Каталог» и «Сделать коробкой», есть привязка', (
    WidgetTester tester,
  ) async {
    final String itemId = store.items.single.id;

    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();

    expect(find.text('Зимняя обувь'), findsOneWidget);
    expect(find.text('Open catalog'), findsNothing);
    expect(find.text('Make box'), findsNothing);
    await tester.dragUntilVisible(
      find.text('Delete'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('у коробки в карточке есть «Каталог», но нет «Соседей»', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: box.id)));
    await tester.pumpAndSettle();

    expect(find.text('Open catalog'), findsOneWidget);
    expect(find.text('Neighbors'), findsNothing);
  });

  testWidgets('кнопка «Соседи» открывает список связанных якорей', (
    WidgetTester tester,
  ) async {
    final Anchor second = store.addAnchor(name: 'Правый отсек', nfcUid: 'A-2');
    store.setNeighbors(anchor.id, <String>[second.id]);

    await tester.pumpWidget(_wrap(store, EntityPage(entityId: anchor.id)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Neighbors'));
    await tester.pumpAndSettle();

    expect(find.text('Правый отсек'), findsOneWidget);
    expect(find.text('A-2'), findsOneWidget);
  });

  testWidgets('без соседей список пуст', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: anchor.id)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Neighbors'));
    await tester.pumpAndSettle();

    expect(find.text('No neighbors yet'), findsOneWidget);
  });

  testWidgets('стёртое название новой вещи удаляет вещь', (
    WidgetTester tester,
  ) async {
    final CatalogStore empty = CatalogStore();
    await tester.pumpWidget(_wrap(empty, const EntityPage()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'К');
    await tester.pumpAndSettle();
    expect(empty.items, hasLength(1));

    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();

    expect(empty.items, isEmpty);
    expect(find.text('New item'), findsOneWidget);
  });

  testWidgets('в заголовке карточки иконка её вида', (
    WidgetTester tester,
  ) async {
    Future<Icon> kindIcon(String entityId) async {
      await tester.pumpWidget(
        _wrap(
          store,
          EntityPage(key: ValueKey<String>(entityId), entityId: entityId),
        ),
      );
      await tester.pumpAndSettle();
      return tester.widget<Icon>(
        find.byKey(const ValueKey<String>('entity-kind-icon')),
      );
    }

    expect((await kindIcon(anchor.id)).icon, Icons.anchor_outlined);
    expect((await kindIcon(box.id)).icon, Icons.inventory_2_outlined);
    expect((await kindIcon(store.items.single.id)).icon, Icons.toys_outlined);
  });

  testWidgets('удаление спрашивает подтверждение и удаляет сущность', (
    WidgetTester tester,
  ) async {
    final String itemId = store.items.single.id;
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.text('Delete'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete').last);
    await tester.pumpAndSettle();

    expect(store.items, isEmpty);
  });

  testWidgets('превращение якоря в коробку подтверждается', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: anchor.id)));
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.text('Make box'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Make box'));
    await tester.pumpAndSettle();

    expect(find.text('Make it a box?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Make box').last);
    await tester.pumpAndSettle();

    expect(store.anchorById(anchor.id), isNull);
    expect(store.boxById(anchor.id), isNotNull);
    expect(store.boxById(box.id)!.anchorId, isNull);
  });

  testWidgets('в карточке вещи порядок: описание, привязка, теги, фото', (
    WidgetTester tester,
  ) async {
    final String itemId = store.items.single.id;
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();

    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    final double descriptionY = top('add description');
    final double bindingY = top('Зимняя обувь');
    final double tagsY = top('Tags');
    final double photosY = top('Photos: (none)');

    expect(descriptionY, lessThan(bindingY));
    expect(bindingY, lessThan(tagsY));
    expect(tagsY, lessThan(photosY));
  });
}
