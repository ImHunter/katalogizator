import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/app.dart';
import 'package:katalogizator/core/app_settings.dart';
import 'package:katalogizator/features/items/items_store.dart';

Widget _buildApp(ItemsStore store) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppSettings>(create: (_) => AppSettings()),
      ChangeNotifierProvider<ItemsStore>.value(value: store),
    ],
    child: const KatalogizatorApp(),
  );
}

void main() {
  testWidgets('пустой каталог показывает приглашение добавить запись',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildApp(ItemsStore()));
    await tester.pumpAndSettle();

    expect(find.text('Nothing here yet'), findsOneWidget);
  });

  testWidgets('форма добавления создаёт запись', (WidgetTester tester) async {
    final ItemsStore store = ItemsStore();
    await tester.pumpWidget(_buildApp(store));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Dune');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(store.items, hasLength(1));
    expect(store.items.single.name, 'Dune');
    expect(find.text('Dune'), findsOneWidget);
  });

  testWidgets('переключение языка меняет подписи', (WidgetTester tester) async {
    await tester.pumpWidget(_buildApp(ItemsStore()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Russian'));
    await tester.pumpAndSettle();

    // «Настройки» встречается дважды (заголовок экрана и подпись вкладки),
    // поэтому проверяем уникальный заголовок раздела.
    expect(find.text('Язык'), findsOneWidget);
  });
}
