import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/data/nfc/scan_controller.dart';
import 'package:katalogizator/features/catalog/entity_page.dart';
import 'package:katalogizator/features/catalog/new_entity_sheet.dart';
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
  testWidgets('незнакомая метка: меню из коробки, якоря и пропуска', (
    WidgetTester tester,
  ) async {
    EntityKind? picked;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (BuildContext context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async {
                  picked = await showNewTagMenu(context);
                },
                child: const Text('scan'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('scan'));
    await tester.pumpAndSettle();

    expect(find.text('This is a box'), findsOneWidget);
    expect(find.text('This is an anchor'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('This is a box'));
    await tester.pumpAndSettle();

    expect(picked, EntityKind.box);
  });

  testWidgets('новая коробка заводится с NFC-кодом скана', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();

    await tester.pumpWidget(
      _wrap(store, const EntityPage(newKind: EntityKind.box, nfcUid: 'T-1')),
    );
    await tester.pumpAndSettle();

    expect(find.text('New box'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Коробка 12');
    await tester.pumpAndSettle();

    expect(store.boxes, hasLength(1));
    expect(store.boxes.single.name, 'Коробка 12');
    expect(store.boxes.single.nfcUid, 'T-1');
  });

  testWidgets('новый якорь заводится с NFC-кодом скана', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();

    await tester.pumpWidget(
      _wrap(store, const EntityPage(newKind: EntityKind.anchor, nfcUid: 'T-2')),
    );
    await tester.pumpAndSettle();

    expect(find.text('New anchor'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Левый отсек');
    await tester.pumpAndSettle();

    expect(store.anchors, hasLength(1));
    expect(store.anchors.single.nfcUid, 'T-2');
  });

  testWidgets('коробка без NFC-кода создаётся', (WidgetTester tester) async {
    final CatalogStore store = CatalogStore();

    await tester.pumpWidget(
      _wrap(store, const EntityPage(newKind: EntityKind.box)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Коробка');
    await tester.pumpAndSettle();

    expect(store.boxes, hasLength(1));
    expect(store.boxes.single.name, 'Коробка');
    expect(store.boxes.single.nfcUid, isNull);
  });

  testWidgets('якорь без NFC-кода создаётся', (WidgetTester tester) async {
    final CatalogStore store = CatalogStore();

    await tester.pumpWidget(
      _wrap(store, const EntityPage(newKind: EntityKind.anchor)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Левый отсек');
    await tester.pumpAndSettle();

    expect(store.anchors, hasLength(1));
    expect(store.anchors.single.name, 'Левый отсек');
    expect(store.anchors.single.nfcUid, isNull);
  });
}
