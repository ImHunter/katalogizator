import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/app.dart';
import 'package:katalogizator/core/app_settings.dart';
import 'package:katalogizator/core/storage/app_storage.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/db/app_database.dart' show AppDatabase;
import 'package:katalogizator/data/db/catalog_persistence.dart';
import 'package:katalogizator/application/scan/scan_controller.dart';

import 'support/fake_nfc_scanner.dart';

class _TogglePersistence extends CatalogPersistence {
  _TogglePersistence(super.db);

  bool fail = true;

  @override
  Future<void> save(CatalogData data) async {
    if (fail) {
      throw StateError('диск переполнен');
    }
    await super.save(data);
  }
}

Widget _buildApp(CatalogStore store) {
  return _buildAppWith(
    store,
    ScanController(scanner: FakeNfcScanner(), store: store),
  );
}

Widget _buildAppWith(CatalogStore store, ScanController scan) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppSettings>(create: (_) => AppSettings()),
      ChangeNotifierProvider<CatalogStore>.value(value: store),
      ChangeNotifierProvider<ScanController>.value(value: scan),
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

  testWidgets('ошибка сохранения показывает баннер и позволяет повторить', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final _TogglePersistence persistence = _TogglePersistence(db);
    final CatalogStore store = CatalogStore(persistence: persistence);
    await tester.pumpWidget(_buildApp(store));
    await tester.pumpAndSettle();

    store.addAnchor(name: 'Якорь', nfcUid: 'A-1');
    await tester.pumpAndSettle();

    expect(
      find.text('Could not save changes. Check free space and try again.'),
      findsOneWidget,
    );

    persistence.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not save changes. Check free space and try again.'),
      findsNothing,
    );
    expect(store.lastSaveError, isNull);
    expect((await persistence.load()).anchors, hasLength(1));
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

  testWidgets('меню каталога ведёт в настройки и не дублирует «О программе»', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildApp(CatalogStore()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('About'), findsNothing);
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

  testWidgets('экран не гаснет в поиске и при определении соседей', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final String anchorId = store.addAnchor(name: 'A', nfcUid: 'A-1').id;
    final String itemId = store
        .addItem(name: 'Sneakers', anchorId: anchorId)
        .id;
    final FakeNfcScanner scanner = FakeNfcScanner();
    final ScanController scan = ScanController(scanner: scanner, store: store);
    addTearDown(scan.dispose);
    addTearDown(scanner.close);

    const MethodChannel channel = MethodChannel('katalogizator/screen');
    final List<MethodCall> calls = <MethodCall>[];
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(_buildAppWith(store, scan));
    await tester.pumpAndSettle();

    expect(scan.startSearch(itemId), isTrue);
    await tester.pump();
    expect(calls.last.arguments, <String, Object>{'enabled': true});

    scan.stopMode();
    await tester.pump();
    expect(calls.last.arguments, <String, Object>{'enabled': false});

    expect(scan.startNeighbors(anchorId), isTrue);
    await tester.pump();
    expect(calls.last.arguments, <String, Object>{'enabled': true});

    scan.stopMode();
    await tester.pump();
    expect(calls.last.arguments, <String, Object>{'enabled': false});
  });
}
