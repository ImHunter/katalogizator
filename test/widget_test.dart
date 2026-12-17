import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/app.dart';
import 'package:katalogizator/core/app_settings.dart';
import 'package:katalogizator/core/storage/app_storage.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/nfc/scan_controller.dart';

import 'support/fake_nfc_scanner.dart';

Widget _buildApp(CatalogStore store) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppSettings>(create: (_) => AppSettings()),
      ChangeNotifierProvider<CatalogStore>.value(value: store),
      ChangeNotifierProvider<ScanController>(
        create: (_) => ScanController(scanner: FakeNfcScanner(), store: store),
      ),
      Provider<AppStorage>.value(
        value: AppStorage(root: Directory.systemTemp.path, onSd: false),
      ),
    ],
    child: const KatalogizatorApp(),
  );
}

void main() {
  testWidgets('пустой каталог показывает приглашение добавить вещь', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildApp(CatalogStore()));
    await tester.pumpAndSettle();

    expect(find.text('Catalog is empty'), findsOneWidget);
  });

  testWidgets('кнопка (+) создаёт вещь и открывает карточку', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    await tester.pumpWidget(_buildApp(store));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('New item'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Dune',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(store.items, hasLength(1));
    expect(store.items.single.name, 'Dune');
  });

  testWidgets('меню каталога ведёт в настройки и о программе', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildApp(CatalogStore()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
  });

  testWidgets('меню каталога открывает теги', (WidgetTester tester) async {
    await tester.pumpWidget(_buildApp(CatalogStore()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tags'));
    await tester.pumpAndSettle();

    expect(find.text('No tag types yet'), findsOneWidget);
  });
}
