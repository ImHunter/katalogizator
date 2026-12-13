import 'package:flutter_test/flutter_test.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/photo_service.dart';
import 'package:material_ui/material_ui.dart';

import 'package:katalogizator_prototype/app.dart';
import 'package:katalogizator_prototype/seed.dart';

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
}
