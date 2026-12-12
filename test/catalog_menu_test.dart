import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/features/catalog/catalog_view.dart';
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
        body: CatalogView(
          controller: controller,
          onOpenEntity: onOpenEntity,
        ),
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
    box = store.addBox(name: 'Зимняя обувь', nfcUid: 'B-1', anchorId: anchor.id);
    store.addItem(name: 'Кроссовки', boxId: box.id);
  });

  testWidgets('долгий тап по якорю: карточка, каталог, удаление',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(store, controller));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Левый отсек'));
    await tester.pumpAndSettle();

    expect(find.text('Open card'), findsOneWidget);
    expect(find.text('Open catalog'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('долгий тап по коробке тоже даёт «открыть каталог»',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(store, controller));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Зимняя обувь'));
    await tester.pumpAndSettle();

    expect(find.text('Open catalog'), findsOneWidget);
  });

  testWidgets('у вещи «открыть каталог» нет',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(store, controller));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Кроссовки'));
    await tester.pumpAndSettle();

    expect(find.text('Open card'), findsOneWidget);
    expect(find.text('Open catalog'), findsNothing);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('«открыть каталог» у якоря фильтрует виджет',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(store, controller));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Левый отсек'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open catalog'));
    await tester.pumpAndSettle();

    expect(controller.scope.anchorId, anchor.id);
  });

  testWidgets('«открыть карточку» из меню якоря отдаёт якорь хозяину',
      (WidgetTester tester) async {
    Entity? opened;
    await tester.pumpWidget(
      _wrap(store, controller, onOpenEntity: (Entity entity) => opened = entity),
    );
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Левый отсек'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();

    expect(opened?.id, anchor.id);
  });

  testWidgets('коробку из меню можно удалить после подтверждения',
      (WidgetTester tester) async {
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
  });
}
