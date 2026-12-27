import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/core/tag_colors.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/data/models/item_photo.dart';
import 'package:katalogizator/features/catalog/catalog_view.dart';
import 'package:katalogizator/features/catalog/item_pictogram.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

Widget _wrap(
  CatalogStore store,
  CatalogController controller, {
  ValueChanged<Entity>? onOpenEntity,
}) {
  return MultiProvider(
    providers: <ChangeNotifierProvider<CatalogStore>>[
      ChangeNotifierProvider<CatalogStore>.value(value: store),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: CatalogView(controller: controller, onOpenEntity: onOpenEntity),
      ),
    ),
  );
}

void main() {
  late CatalogStore store;
  late CatalogController controller;
  late Anchor anchor;
  late Box box;

  setUp(() {
    store = CatalogStore();
    controller = CatalogController();
    anchor = store.addAnchor(name: 'Левый отсек', nfcUid: 'A-1');
    box = store.addBox(
      name: 'Зимняя обувь',
      nfcUid: 'B-1',
      anchorId: anchor.id,
    );
    store.addItem(name: 'Кроссовки', boxId: box.id);
  });

  testWidgets('долгий тап по якорю: карточка, каталог, удаление', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, controller));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Левый отсек'));
    await tester.pumpAndSettle();

    expect(find.text('Open card'), findsOneWidget);
    expect(find.text('Open catalog'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);

    final ColorScheme colors = Theme.of(tester.element(find.text('Delete')))
        .colorScheme;
    final ListTile deleteTile = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Delete'),
    );
    expect(deleteTile.textColor, colors.error);
    expect(deleteTile.iconColor, colors.error);
  });

  testWidgets('долгий тап по коробке тоже даёт «открыть каталог»', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, controller));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Зимняя обувь'));
    await tester.pumpAndSettle();

    expect(find.text('Open catalog'), findsOneWidget);
  });

  testWidgets(
    'в каталоге у якоря и коробки иконки вида, у вещи — пиктограмма',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrap(store, controller));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.anchor_outlined), findsOneWidget);
      expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
      expect(find.byIcon(Icons.toys_outlined), findsNothing);
      expect(find.byType(ItemPictogram), findsOneWidget);
      final Image icon = tester.widget<Image>(
        find.descendant(
          of: find.byType(ItemPictogram),
          matching: find.byType(Image),
        ),
      );
      expect(
        (icon.image as AssetImage).assetName,
        'assets/icons/items/item_empty_light.png',
      );
    },
  );

  testWidgets('пиктограмма вещи отражает наличие фото и описания', (
    WidgetTester tester,
  ) async {
    final CatalogStore ownStore = CatalogStore();
    final Anchor ownAnchor = ownStore.addAnchor(name: 'Якорь');
    final Box ownBox = ownStore.addBox(name: 'Коробка', anchorId: ownAnchor.id);
    ownStore.addItem(name: 'Пустая', boxId: ownBox.id);
    ownStore.addItem(
      name: 'С описанием',
      boxId: ownBox.id,
      description: 'Описание',
    );
    const ItemPhoto photo = ItemPhoto(id: 'photo-1', path: 'photo.webp');
    ownStore.addItem(
      name: 'С фото',
      boxId: ownBox.id,
      photos: const <ItemPhoto>[photo],
    );
    ownStore.addItem(
      name: 'С фото и описанием',
      boxId: ownBox.id,
      description: 'Описание',
      photos: const <ItemPhoto>[photo],
    );

    await tester.pumpWidget(_wrap(ownStore, CatalogController()));
    await tester.pumpAndSettle();

    String assetOf(String name) {
      final Finder tile = find.ancestor(
        of: find.text(name),
        matching: find.byType(ListTile),
      );
      final Image icon = tester.widget<Image>(
        find.descendant(
          of: find.descendant(of: tile, matching: find.byType(ItemPictogram)),
          matching: find.byType(Image),
        ),
      );
      return (icon.image as AssetImage).assetName;
    }

    expect(assetOf('Пустая'), 'assets/icons/items/item_empty_light.png');
    expect(assetOf('С описанием'), 'assets/icons/items/item_text_light.png');
    expect(assetOf('С фото'), 'assets/icons/items/item_photo_light.png');
    expect(
      assetOf('С фото и описанием'),
      'assets/icons/items/item_photo_text_light.png',
    );
  });

  testWidgets(
    'долгий тап по пустому месту заголовка якоря тоже открывает меню',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrap(store, controller));
      await tester.pumpAndSettle();

      final Finder header = find.byKey(
        ValueKey<String>('entity-header-${anchor.id}'),
      );
      final Rect rect = tester.getRect(header);
      // Ближе к правому краю заголовка, а не по тексту.
      await tester.longPressAt(Offset(rect.right - 8, rect.center.dy));
      await tester.pumpAndSettle();

      expect(find.text('Open card'), findsOneWidget);
      expect(find.text('Open catalog'), findsOneWidget);
    },
  );

  testWidgets('у вещи «открыть каталог» нет', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(store, controller));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Кроссовки'));
    await tester.pumpAndSettle();

    expect(find.text('Open card'), findsOneWidget);
    expect(find.text('Open catalog'), findsNothing);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('«открыть каталог» у якоря фильтрует виджет', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, controller));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Левый отсек'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open catalog'));
    await tester.pumpAndSettle();

    expect(controller.scope.anchorId, anchor.id);
  });

  testWidgets('«открыть карточку» из меню якоря отдаёт якорь хозяину', (
    WidgetTester tester,
  ) async {
    Entity? opened;
    await tester.pumpWidget(
      _wrap(
        store,
        controller,
        onOpenEntity: (Entity entity) => opened = entity,
      ),
    );
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Левый отсек'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();

    expect(opened?.id, anchor.id);
  });

  testWidgets('поиск раскрывает якоря с совпадениями', (
    WidgetTester tester,
  ) async {
    final Anchor second = store.addAnchor(name: 'Правый отсек', nfcUid: 'A-2');
    final Box secondBox = store.addBox(
      name: 'Летнее',
      nfcUid: 'B-2',
      anchorId: second.id,
    );
    store.addItem(name: 'Кроссовки синие', boxId: secondBox.id);

    await tester.pumpWidget(_wrap(store, controller));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'кросс');
    await tester.pumpAndSettle();

    // Второй якорь должен быть раскрыт, иначе совпадение спрятано.
    expect(find.text('Кроссовки синие'), findsOneWidget);
  });

  testWidgets('поиск находит вещь по названию коробки', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, controller));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'зимн');
    await tester.pumpAndSettle();

    expect(find.text('Кроссовки'), findsOneWidget);
  });

  testWidgets('коробку из меню можно удалить после подтверждения', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, controller));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Зимняя обувь'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(store.boxById(box.id), isNull);
    expect(store.items.single.boxId, isNull);

    // Удаление можно отменить из снэкбара (FR-32).
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.boxById(box.id), isNotNull);
    expect(store.boxById(box.id)!.anchorId, anchor.id);
    expect(store.items.single.boxId, box.id);
    expect(store.items.single.anchorId, isNull);
  });

  testWidgets('чипсы фильтра тегов окрашены в цвет вида', (
    WidgetTester tester,
  ) async {
    final int argb = kTagTypeColors[1];
    final String typeId = store.addTagType('Сезон', color: argb).id;
    store.addTag(tagTypeId: typeId, name: 'Зимняя');

    await tester.pumpWidget(_wrap(store, controller));
    await tester.pumpAndSettle();

    final ColorScheme colors = Theme.of(
      tester.element(find.byType(FilterChip).first),
    ).colorScheme;
    FilterChip chip() =>
        tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'Зимняя'));
    expect(chip().selected, isFalse);
    expect(chip().backgroundColor, tagFilterBackground(argb, colors.surface));
    expect(chip().selectedColor, tagColorBackground(argb));
    expect(chip().side?.color, tagColorBackground(argb));

    await tester.tap(find.text('Зимняя'));
    await tester.pumpAndSettle();
    expect(chip().selected, isTrue);
    expect(chip().labelStyle?.color, tagColorForeground(argb));
    expect(chip().checkmarkColor, tagColorForeground(argb));
  });
}
