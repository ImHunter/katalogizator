import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/core/theme.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:katalogizator/features/catalog/entity_page.dart';
import 'package:katalogizator/features/catalog/tags_page.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

import 'support/fake_nfc_scanner.dart';

Widget _wrap(CatalogStore store, Widget child, {ThemeData? theme}) {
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
      theme: theme,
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
    expect(find.text('Delete box'), findsOneWidget);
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
            find.descendant(
              of: find.byKey(const ValueKey<String>('catalog-scope-icon')),
              matching: find.byType(Icon),
            ),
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

  testWidgets('у вещи две строки привязки и нет кнопки «Привязать»', (
    WidgetTester tester,
  ) async {
    final String itemId = store.items.single.id;

    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();

    expect(find.text('Box'), findsOneWidget);
    expect(find.text('Anchor'), findsOneWidget);
    expect(find.text('Зимняя обувь'), findsOneWidget);
    expect(find.text('Левый отсек'), findsOneWidget);
    expect(find.text('Find'), findsOneWidget);
    expect(find.text('Bind'), findsNothing);
    expect(find.text('Open catalog'), findsNothing);
    expect(find.text('Make box'), findsNothing);
    await tester.dragUntilVisible(
      find.text('Delete item'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(find.text('Delete item'), findsOneWidget);
  });

  testWidgets('у коробки в карточке есть «Каталог», но нет «Соседей»', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: box.id)));
    await tester.pumpAndSettle();

    expect(find.text('Open catalog'), findsOneWidget);
    expect(find.text('Neighbors'), findsNothing);
  });

  testWidgets('строка соседей открывает список связанных якорей', (
    WidgetTester tester,
  ) async {
    final Anchor second = store.addAnchor(name: 'Правый отсек', nfcUid: 'A-2');
    store.setNeighbors(anchor.id, <String>[second.id]);

    await tester.pumpWidget(_wrap(store, EntityPage(entityId: anchor.id)));
    await tester.pumpAndSettle();

    expect(find.text('Neighbors: 1'), findsOneWidget);
    expect(find.text('Neighbors'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('anchor-neighbors-row')),
        matching: find.byIcon(Icons.chevron_right),
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('anchor-neighbors-row')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Правый отсек'), findsOneWidget);
    expect(find.text('A-2'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('neighbors-anchor-name')),
      findsOneWidget,
    );
    expect(find.text('Левый отсек'), findsOneWidget);
  });

  testWidgets('без соседей список пуст', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: anchor.id)));
    await tester.pumpAndSettle();

    expect(find.text('Neighbors: 0'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('anchor-neighbors-row')),
    );
    await tester.pumpAndSettle();

    expect(find.text('No neighbors yet'), findsOneWidget);
  });

  testWidgets('в карточке иконка её вида', (
    WidgetTester tester,
  ) async {
    Future<Finder> kindIcon(String entityId, {ThemeData? theme}) async {
      await tester.pumpWidget(
        _wrap(
          store,
          EntityPage(key: ValueKey<String>(entityId), entityId: entityId),
          theme: theme,
        ),
      );
      await tester.pumpAndSettle();
      return find.byKey(const ValueKey<String>('entity-kind-icon'));
    }

    IconData iconOf(Finder kindIcon) {
      return tester
          .widget<Icon>(
            find.descendant(of: kindIcon, matching: find.byType(Icon)),
          )
          .icon!;
    }

    String itemIconAsset(Finder kindIcon) {
      final Image image = tester.widget<Image>(
        find.descendant(of: kindIcon, matching: find.byType(Image)),
      );
      return (image.image as AssetImage).assetName;
    }

    expect(iconOf(await kindIcon(anchor.id)), Icons.anchor_outlined);
    expect(iconOf(await kindIcon(box.id)), Icons.inventory_2_outlined);

    final String itemId = store.items.single.id;
    expect(
      itemIconAsset(await kindIcon(itemId)),
      'assets/icons/items/item_outline_light.png',
    );
    expect(
      itemIconAsset(await kindIcon(itemId, theme: buildTheme(Brightness.dark))),
      'assets/icons/items/item_outline_dark.png',
    );
  });

  testWidgets(
    'в карточке пиктограмма и редактируемое наименование, без дубля в шапке',
    (WidgetTester tester) async {
      final List<(String, String, String)> cards = <(String, String, String)>[
        (anchor.id, 'Anchor', anchor.name),
        (box.id, 'Box', box.name),
        (store.items.single.id, 'Item', store.items.single.name),
      ];

      for (final (String id, String kindLabel, String name) in cards) {
        await tester.pumpWidget(
          _wrap(
            store,
            EntityPage(key: ValueKey<String>(id), entityId: id),
          ),
        );
        await tester.pumpAndSettle();

        // В шапке экрана — вид сущности словами; заголовка с именем нет.
        expect(find.text(kindLabel), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('entity-title')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('entity-kind-label')),
          findsNothing,
        );

        // Имя показано один раз — в редактируемом поле карточки.
        expect(find.text(name), findsOneWidget);

        // Пиктограмма вида стоит слева от имени.
        final Finder icon = find.byKey(
          const ValueKey<String>('entity-kind-icon'),
        );
        expect(icon, findsOneWidget);
        expect(
          tester.getTopLeft(icon).dx,
          lessThan(tester.getTopLeft(find.text(name)).dx),
        );

        // Тап по имени превращает его в поле ввода.
        await tester.tap(find.text(name));
        await tester.pump();
        final TextField field = tester.widget<TextField>(
          find.byType(TextField),
        );
        expect(field.controller?.text, name);
      }
    },
  );

  testWidgets('удаление спрашивает подтверждение и удаляет сущность', (
    WidgetTester tester,
  ) async {
    final String itemId = store.items.single.id;
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.text('Delete item'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete item'));
    await tester.pumpAndSettle();

    expect(find.text('Delete?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete').last);
    await tester.pumpAndSettle();

    expect(store.items, isEmpty);
  });

  testWidgets('кнопка удаления называет вид сущности', (
    WidgetTester tester,
  ) async {
    final List<(String, String)> cases = <(String, String)>[
      (anchor.id, 'Delete anchor'),
      (box.id, 'Delete box'),
      (store.items.single.id, 'Delete item'),
    ];
    for (final (String id, String label) in cases) {
      await tester.pumpWidget(_wrap(store, EntityPage(entityId: id)));
      await tester.pumpAndSettle();

      await tester.dragUntilVisible(
        find.text(label),
        find.byType(ListView).first,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();

      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('после удаления из карточки «Отменить» остаётся на экране', (
    WidgetTester tester,
  ) async {
    final String itemId = store.items.single.id;
    await tester.pumpWidget(
      _wrap(
        store,
        Builder(
          builder: (BuildContext context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => EntityPage(entityId: itemId),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.text('Delete item'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete item'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete').last);
    await tester.pumpAndSettle();

    expect(find.byType(EntityPage), findsNothing);
    expect(store.items, isEmpty);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.items.single.id, itemId);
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

  testWidgets('якорь вещи без коробки показывается вручную', (
    WidgetTester tester,
  ) async {
    final item = store.addItem(name: 'Ботинки', anchorId: anchor.id);

    await tester.pumpWidget(_wrap(store, EntityPage(entityId: item.id)));
    await tester.pumpAndSettle();

    expect(find.text('Item without box'), findsOneWidget);
    expect(find.text('Anchor'), findsOneWidget);
    expect(find.text('Левый отсек'), findsOneWidget);
  });

  testWidgets('якорь вещи в коробке без якоря записывается коробке', (
    WidgetTester tester,
  ) async {
    final Box emptyBox = store.addBox(name: 'Без якоря', nfcUid: 'B-3');
    final item = store.addItem(name: 'Ботинки', boxId: emptyBox.id);
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: item.id)));
    await tester.pumpAndSettle();
    expect(find.text('No anchor'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('item-anchor-pick')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(ValueKey<String>('picker-anchor-${anchor.id}')),
    );
    await tester.pumpAndSettle();

    final updated = store.itemById(item.id)!;
    expect(updated.boxId, emptyBox.id);
    expect(updated.anchorId, isNull);
    expect(store.boxById(emptyBox.id)!.anchorId, anchor.id);
    expect(find.text('Левый отсек'), findsOneWidget);
    expect(find.text('No anchor'), findsNothing);
  });

  testWidgets('лупа коробки показывает коробки якоря, ищет и выбирает', (
    WidgetTester tester,
  ) async {
    final Box otherInAnchor = store.addBox(
      name: 'Летняя обувь',
      nfcUid: 'B-2',
      anchorId: anchor.id,
    );
    final Anchor otherAnchor = store.addAnchor(name: 'Правый отсек');
    final Box foreign = store.addBox(
      name: 'Чужая коробка',
      nfcUid: 'B-3',
      anchorId: otherAnchor.id,
    );
    final String itemId = store.items.single.id;

    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-box-pick')));
    await tester.pumpAndSettle();
    expect(find.text('Choose box'), findsOneWidget);
    final ListTile selectedBoxTile = tester.widget<ListTile>(
      find.byKey(ValueKey<String>('picker-box-${box.id}')),
    );
    expect(selectedBoxTile.selected, isTrue);
    expect((selectedBoxTile.title! as Text).style?.fontWeight, FontWeight.w600);
    expect(selectedBoxTile.trailing, isNull);
    final ListTile otherBoxTile = tester.widget<ListTile>(
      find.byKey(ValueKey<String>('picker-box-${otherInAnchor.id}')),
    );
    expect(otherBoxTile.selected, isFalse);
    expect(
      find.byKey(ValueKey<String>('picker-box-${box.id}')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey<String>('picker-box-${otherInAnchor.id}')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey<String>('picker-box-${foreign.id}')),
      findsNothing,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('picker-box-search')),
      'Летняя',
    );
    await tester.pump();
    expect(
      find.byKey(ValueKey<String>('picker-box-${otherInAnchor.id}')),
      findsOneWidget,
    );
    expect(find.byKey(ValueKey<String>('picker-box-${box.id}')), findsNothing);

    await tester.tap(
      find.byKey(ValueKey<String>('picker-box-${otherInAnchor.id}')),
    );
    await tester.pumpAndSettle();
    expect(store.itemById(itemId)!.boxId, otherInAnchor.id);
    expect(find.text('Choose box'), findsNothing);
  });

  testWidgets('«Без коробки» сохраняет якорь вещи', (
    WidgetTester tester,
  ) async {
    final String itemId = store.items.single.id;
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-box-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('picker-clear-box')));
    await tester.pumpAndSettle();

    final item = store.itemById(itemId)!;
    expect(item.boxId, isNull);
    expect(item.anchorId, anchor.id);
    expect(find.text('Item without box'), findsOneWidget);
    expect(find.text('Левый отсек'), findsOneWidget);
  });

  testWidgets('без якоря выбор коробки показывает все коробки', (
    WidgetTester tester,
  ) async {
    final Box boxOther = store.addBox(name: 'Летняя обувь', nfcUid: 'B-2');
    final Anchor otherAnchor = store.addAnchor(name: 'Правый отсек');
    final Box boxForeign = store.addBox(
      name: 'Чужая коробка',
      nfcUid: 'B-3',
      anchorId: otherAnchor.id,
    );
    final item = store.addItem(name: 'Ботинки');

    await tester.pumpWidget(_wrap(store, EntityPage(entityId: item.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-box-pick')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(ValueKey<String>('picker-box-${boxOther.id}')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey<String>('picker-box-${boxForeign.id}')),
      findsOneWidget,
    );
    final ListTile clearTile = tester.widget<ListTile>(
      find.byKey(const ValueKey<String>('picker-clear-box')),
    );
    expect(clearTile.selected, isTrue);
    expect((clearTile.title! as Text).style?.fontWeight, FontWeight.w600);
  });

  testWidgets('лупа якоря: другой якорь снимает коробку', (
    WidgetTester tester,
  ) async {
    final Anchor other = store.addAnchor(name: 'Правый отсек');
    final String itemId = store.items.single.id;
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-anchor-pick')));
    await tester.pumpAndSettle();
    expect(find.text('Choose anchor'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('picker-context')),
      findsNothing,
    );
    final ListTile currentAnchorTile = tester.widget<ListTile>(
      find.byKey(ValueKey<String>('picker-anchor-${anchor.id}')),
    );
    expect(currentAnchorTile.selected, isTrue);
    expect(
      (currentAnchorTile.title! as Text).style?.fontWeight,
      FontWeight.w600,
    );
    final ListTile clearRow = tester.widget<ListTile>(
      find.byKey(const ValueKey<String>('picker-clear-anchor')),
    );
    expect(clearRow.enabled, isFalse);

    await tester.enterText(
      find.byKey(const ValueKey<String>('picker-anchor-search')),
      'Прав',
    );
    await tester.pump();
    expect(
      find.byKey(ValueKey<String>('picker-anchor-${anchor.id}')),
      findsNothing,
    );
    expect(
      find.byKey(ValueKey<String>('picker-anchor-${other.id}')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(ValueKey<String>('picker-anchor-${other.id}')));
    await tester.pumpAndSettle();
    final item = store.itemById(itemId)!;
    expect(item.boxId, isNull);
    expect(item.anchorId, other.id);
  });

  testWidgets('лупа якоря: тот же якорь оставляет коробку', (
    WidgetTester tester,
  ) async {
    final String itemId = store.items.single.id;
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-anchor-pick')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(ValueKey<String>('picker-anchor-${anchor.id}')),
    );
    await tester.pumpAndSettle();

    final item = store.itemById(itemId)!;
    expect(item.boxId, box.id);
    expect(item.anchorId, isNull);
  });

  testWidgets('новая коробка из выборщика получает якорь и выбирается', (
    WidgetTester tester,
  ) async {
    final String itemId = store.items.single.id;
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-box-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('picker-add-box')));
    await tester.pumpAndSettle();
    expect(find.text('New box'), findsOneWidget);
    final TextField boxName = tester.widget<TextField>(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
    );
    expect(boxName.textCapitalization, TextCapitalization.sentences);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Новая коробка',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    final Box created = store.boxes.firstWhere(
      (Box value) => value.name == 'Новая коробка',
    );
    expect(created.anchorId, anchor.id);
    final item = store.itemById(itemId)!;
    expect(item.boxId, created.id);
    expect(item.anchorId, isNull);
    expect(find.text('Choose box'), findsNothing);
    expect(find.text('Make anchor'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('box-anchor-field')),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('item-box-field')),
      findsOneWidget,
    );
    expect(find.text('Новая коробка'), findsOneWidget);
  });

  testWidgets('новый якорь из выборщика выбирается', (
    WidgetTester tester,
  ) async {
    final String itemId = store.items.single.id;
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-anchor-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('picker-add-anchor')));
    await tester.pumpAndSettle();
    expect(find.text('New anchor'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Новый якорь',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    final Anchor created = store.anchors.firstWhere(
      (Anchor value) => value.name == 'Новый якорь',
    );
    final item = store.itemById(itemId)!;
    expect(item.anchorId, created.id);
    expect(item.boxId, isNull);
    expect(find.text('Choose anchor'), findsNothing);
    expect(find.text('Make box'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('item-anchor-field')),
      findsOneWidget,
    );
    expect(find.text('Новый якорь'), findsOneWidget);
  });

  testWidgets('новый якорь из карточки коробки открывает свою карточку', (
    WidgetTester tester,
  ) async {
    final Box emptyBox = store.addBox(name: 'Пустая коробка');
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: emptyBox.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('box-anchor-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('picker-add-anchor')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Новый якорь коробки',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    final Anchor created = store.anchors.firstWhere(
      (Anchor value) => value.name == 'Новый якорь коробки',
    );
    expect(store.boxById(emptyBox.id)!.anchorId, created.id);
    expect(find.text('Make box'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('box-anchor-field')),
      findsOneWidget,
    );
    expect(find.text('Новый якорь коробки'), findsOneWidget);
  });

  testWidgets('в карточке коробки якорь выбирается и очищается', (
    WidgetTester tester,
  ) async {
    final Anchor other = store.addAnchor(name: 'Правый отсек');
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: box.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('box-anchor-pick')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ListTile>(
            find.byKey(ValueKey<String>('picker-anchor-${anchor.id}')),
          )
          .selected,
      isTrue,
    );
    await tester.tap(find.byKey(ValueKey<String>('picker-anchor-${other.id}')));
    await tester.pumpAndSettle();
    expect(store.boxById(box.id)!.anchorId, other.id);

    await tester.tap(find.byKey(const ValueKey<String>('box-anchor-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('picker-clear-anchor')));
    await tester.pumpAndSettle();
    expect(store.boxById(box.id)!.anchorId, isNull);
  });

  testWidgets('без тегов из карточки открывается экран тегов и возвращает', (
    WidgetTester tester,
  ) async {
    final CatalogStore empty = CatalogStore();
    final item = empty.addItem(name: 'Кроссовки');
    await tester.pumpWidget(_wrap(empty, EntityPage(entityId: item.id)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tags'));
    await tester.pumpAndSettle();
    expect(find.byType(TagsPage), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(TagsPage), findsNothing);
    expect(find.byType(EntityPage), findsOneWidget);
  });

  testWidgets('длинный тап в выборе коробки открывает карточку и возвращает', (
    WidgetTester tester,
  ) async {
    final Anchor other = store.addAnchor(name: 'Правый отсек');
    final String itemId = store.items.single.id;
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-box-pick')));
    await tester.pumpAndSettle();

    await tester.longPress(
      find.byKey(ValueKey<String>('picker-box-${box.id}')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Open card'), findsOneWidget);
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();
    expect(find.text('Open catalog'), findsOneWidget);

    store.setBoxAnchor(box.id, other.id);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Choose box'), findsOneWidget);
    expect(
      find.byKey(ValueKey<String>('picker-box-${box.id}')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(ValueKey<String>('picker-box-${box.id}')));
    await tester.pumpAndSettle();
    final item = store.itemById(itemId)!;
    expect(item.boxId, box.id);
    expect(item.anchorId, isNull);
    expect(store.boxById(box.id)!.anchorId, other.id);
  });

  testWidgets('открытая коробка остаётся в выборке при несовпадении поиска', (
    WidgetTester tester,
  ) async {
    final String itemId = store.items.single.id;
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-box-pick')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('picker-box-search')),
      'Зим',
    );
    await tester.pump();
    await tester.longPress(
      find.byKey(ValueKey<String>('picker-box-${box.id}')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();

    store.updateBox(box.copyWith(name: 'Летняя обувь'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Choose box'), findsOneWidget);
    expect(
      find.byKey(ValueKey<String>('picker-box-${box.id}')),
      findsOneWidget,
    );
  });

  testWidgets(
    'тап и долгий тап по полю открывают карточку связанной сущности',
    (WidgetTester tester) async {
      final String itemId = store.items.single.id;
      await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
      await tester.pumpAndSettle();

      final Finder boxField = find.byKey(
        const ValueKey<String>('item-box-field'),
      );
      await tester.tap(
        find.descendant(of: boxField, matching: find.text('Зимняя обувь')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Make anchor'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.longPress(
        find.descendant(of: boxField, matching: find.text('Зимняя обувь')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Make anchor'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      final Finder anchorField = find.byKey(
        const ValueKey<String>('item-anchor-field'),
      );
      await tester.tap(
        find.descendant(of: anchorField, matching: find.text('Левый отсек')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Make box'), findsOneWidget);
    },
  );

  testWidgets('тап по пустому полю открывает выборщик', (
    WidgetTester tester,
  ) async {
    final Item empty = store.addItem(name: 'Ботинки');
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: empty.id)));
    await tester.pumpAndSettle();

    final Finder boxField = find.byKey(
      const ValueKey<String>('item-box-field'),
    );
    await tester.tap(
      find.descendant(of: boxField, matching: find.text('Item without box')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Choose box'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    final Finder anchorField = find.byKey(
      const ValueKey<String>('item-anchor-field'),
    );
    await tester.tap(
      find.descendant(of: anchorField, matching: find.text('No anchor')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Choose anchor'), findsOneWidget);
  });

  testWidgets(
    'тап и долгий тап по якорю в карточке коробки открывают карточку',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrap(store, EntityPage(entityId: box.id)));
      await tester.pumpAndSettle();

      final Finder anchorField = find.byKey(
        const ValueKey<String>('box-anchor-field'),
      );
      await tester.tap(
        find.descendant(of: anchorField, matching: find.text('Левый отсек')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Make box'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.longPress(
        find.descendant(of: anchorField, matching: find.text('Левый отсек')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Make box'), findsOneWidget);
    },
  );

  testWidgets('длинный тап в выборе якоря открывает карточку и возвращает', (
    WidgetTester tester,
  ) async {
    final Anchor other = store.addAnchor(name: 'Правый отсек');
    final String itemId = store.items.single.id;
    await tester.pumpWidget(_wrap(store, EntityPage(entityId: itemId)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-anchor-pick')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('picker-anchor-search')),
      'Прав',
    );
    await tester.pump();
    await tester.longPress(
      find.byKey(ValueKey<String>('picker-anchor-${other.id}')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();
    expect(find.text('Make box'), findsOneWidget);

    store.updateAnchor(other.copyWith(name: 'Центральный отсек'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Choose anchor'), findsOneWidget);
    expect(
      find.byKey(ValueKey<String>('picker-anchor-${other.id}')),
      findsOneWidget,
    );
  });
}
