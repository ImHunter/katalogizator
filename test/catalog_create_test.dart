import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/core/app_settings.dart';
import 'package:katalogizator/core/storage/app_storage.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:katalogizator/features/catalog/catalog_page.dart';
import 'package:katalogizator/features/catalog/catalog_view.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

import 'support/fake_nfc_scanner.dart';

Widget _build(
  CatalogStore store, {
  required EntityKind depth,
  CatalogScope scope = const CatalogScope.all(),
}) {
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
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: CatalogPage(depth: depth, initialScope: scope),
    ),
  );
}

void main() {
  testWidgets('«+» на глубине Коробка создаёт коробку без NFC', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    await tester.pumpWidget(_build(store, depth: EntityKind.box));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('New box'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Коробка без метки',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(store.boxes, hasLength(1));
    expect(store.boxes.single.name, 'Коробка без метки');
    expect(store.boxes.single.nfcUid, isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Коробка без метки'), findsOneWidget);
  });

  testWidgets('«+» на глубине Якорь создаёт якорь без NFC', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    await tester.pumpWidget(_build(store, depth: EntityKind.anchor));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('New anchor'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Якорь без метки',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(store.anchors, hasLength(1));
    expect(store.anchors.single.name, 'Якорь без метки');
    expect(store.anchors.single.nfcUid, isNull);
  });

  testWidgets('коробка из «+» в каталоге якоря получает этот якорь', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'Якорь', nfcUid: 'A-1');
    await tester.pumpWidget(
      _build(
        store,
        depth: EntityKind.box,
        scope: CatalogScope.anchor(anchor.id),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Коробка',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(store.boxes.single.anchorId, anchor.id);
  });
}
