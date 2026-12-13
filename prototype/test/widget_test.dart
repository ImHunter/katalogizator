import 'package:flutter_test/flutter_test.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/photo_service.dart';
import 'package:katalogizator/features/catalog/catalog_view.dart';
import 'package:katalogizator/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator_prototype/app.dart';
import 'package:katalogizator_prototype/l10n/proto_localizations.dart';
import 'package:katalogizator_prototype/screens/catalog_screen.dart';
import 'package:katalogizator_prototype/seed.dart';

Widget _screen(CatalogStore store, Widget child) {
  return ChangeNotifierProvider<CatalogStore>.value(
    value: store,
    child: MaterialApp(
      localizationsDelegates: <LocalizationsDelegate<dynamic>>[
        ...ProtoLocalizations.localizationsDelegates,
        AppLocalizations.delegate,
      ],
      supportedLocales: ProtoLocalizations.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  testWidgets('каталог открывается, поиск фильтрует',
      (WidgetTester tester) async {
    final CatalogStore store = CatalogStore();
    await seedIfEmpty(store);

    await tester.pumpWidget(
      PrototypeApp(store: store, photoService: PhotoService()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Сапоги зимние'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'сандал');
    await tester.pumpAndSettle();

    expect(find.text('Сандалии на липучках'), findsOneWidget);
    expect(find.text('Сапоги зимние'), findsNothing);
  });

  testWidgets('карточка вещи открывается и показывает теги',
      (WidgetTester tester) async {
    final CatalogStore store = CatalogStore();
    await seedIfEmpty(store);

    await tester.pumpWidget(
      PrototypeApp(store: store, photoService: PhotoService()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Сапоги зимние'));
    await tester.pumpAndSettle();

    expect(find.text('Tags'), findsWidgets);
    expect(find.text('Зимняя'), findsOneWidget);
    expect(find.text('Светина'), findsOneWidget);
  });

  testWidgets('в каталоге коробки видно, что открыт её каталог',
      (WidgetTester tester) async {
    final CatalogStore store = CatalogStore();
    await seedIfEmpty(store);
    final Box box =
        store.boxes.firstWhere((Box b) => b.name == 'Зимняя обувь');

    await tester.pumpWidget(
      _screen(
        store,
        CatalogScreen(
          photoService: PhotoService(),
          initialScope: CatalogScope.box(box.id),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Зимняя обувь'), findsWidgets);
    expect(find.text('Box catalog'), findsOneWidget);
  });

  testWidgets('каталог коробки открывается новым экраном и возвращает назад',
      (WidgetTester tester) async {
    final CatalogStore store = CatalogStore();
    await seedIfEmpty(store);

    await tester.pumpWidget(
      PrototypeApp(store: store, photoService: PhotoService()),
    );
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Зимняя обувь'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open catalog'));
    await tester.pumpAndSettle();

    expect(find.text('Box catalog'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Вернулись в общий каталог, приложение не закрылось.
    expect(find.text('Box catalog'), findsNothing);
    expect(find.text('Левый отсек'), findsOneWidget);
  });

  testWidgets('из карточки в каталог и обратно в карточку',
      (WidgetTester tester) async {
    final CatalogStore store = CatalogStore();
    await seedIfEmpty(store);

    await tester.pumpWidget(
      PrototypeApp(store: store, photoService: PhotoService()),
    );
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Зимняя обувь'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open catalog'));
    await tester.pumpAndSettle();
    expect(find.text('Box catalog'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Снова карточка коробки, а не закрытое приложение.
    expect(find.text('Make anchor'), findsOneWidget);
  });
}
