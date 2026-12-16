import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/app.dart';
import 'package:katalogizator/core/app_settings.dart';
import 'package:katalogizator/core/storage/app_storage.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/nfc/scan_controller.dart';
import 'package:katalogizator/data/nfc/scan_mode.dart';
import 'package:katalogizator/features/catalog/entity_page.dart';
import 'package:katalogizator/features/catalog/neighbors_page.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

import 'support/fake_nfc_scanner.dart';

/// Каталог и NFC-окружение для виджет-тестов режимов.
class _Env {
  _Env() {
    store = CatalogStore();
    scanner = FakeNfcScanner();
    now = DateTime(2026, 12, 14, 12, 34, 56);
    anchorA = store.addAnchor(name: 'Left', nfcUid: 'G-A');
    anchorB = store.addAnchor(name: 'Right', nfcUid: 'G-B');
    anchorC = store.addAnchor(name: 'Far', nfcUid: 'G-C');
    store.setNeighbors(anchorA.id, <String>[anchorB.id]);
    boxTarget = store.addBox(
      name: 'Winter',
      nfcUid: 'B-1',
      anchorId: anchorA.id,
    );
    boxOther = store.addBox(
      name: 'Summer',
      nfcUid: 'B-2',
      anchorId: anchorA.id,
    );
    boxNoAnchor = store.addBox(name: 'Loose', nfcUid: 'B-3');
    item = store.addItem(name: 'Sneakers', boxId: boxTarget.id);
    scan = ScanController(scanner: scanner, store: store, now: () => now);
  }

  late final CatalogStore store;
  late final FakeNfcScanner scanner;
  late final ScanController scan;
  late final DateTime now;
  late final Anchor anchorA;
  late final Anchor anchorB;
  late final Anchor anchorC;
  late final Box boxTarget;
  late final Box boxOther;
  late final Box boxNoAnchor;
  late final Item item;

  void dispose() {
    scan.dispose();
    scanner.close();
  }
}

Widget _wrap(CatalogStore store, ScanController scan, Widget child) {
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

/// Экран, открытый поверх кнопки, — чтобы работала системная «Назад».
Widget _wrapWithRoute(CatalogStore store, ScanController scan, Widget page) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CatalogStore>.value(value: store),
      ChangeNotifierProvider<ScanController>.value(value: scan),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (BuildContext context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => Navigator.of(context)
                  .push<void>(MaterialPageRoute<void>(builder: (_) => page)),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('режим поиска: журнал, вердикты и «Бинго» завершает режим', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('nfc-status-strip')),
      findsOneWidget,
    );
    expect(find.text('Find'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('item-find-button')));
    await tester.pumpAndSettle();
    expect(find.text('Finish search'), findsOneWidget);
    expect(find.text('Bind'), findsNothing);

    env.scanner.scan('B-2');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Hot'), findsOneWidget);
    expect(find.text('Summer'), findsOneWidget);
    expect(find.text('12:34:56'), findsOneWidget);

    env.scanner.scan('G-C');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Cold'), findsOneWidget);
    expect(find.text('Far'), findsOneWidget);

    env.scanner.scan('B-1');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Bingo'), findsOneWidget);
    expect(find.text('Finish search'), findsNothing);
    expect(find.text('Find'), findsOneWidget);
    expect(env.scan.mode, isA<NormalScanMode>());
    // Журнал остаётся видимым после завершения поиска.
    expect(find.text('Summer'), findsOneWidget);
  });

  testWidgets('уход с карточки во время поиска спрашивает подтверждение', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrapWithRoute(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-find-button')));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Finish search?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(env.scan.mode, isA<SearchScanMode>());
    expect(find.byType(EntityPage), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Finish'));
    await tester.pumpAndSettle();
    expect(find.byType(EntityPage), findsNothing);
    expect(env.scan.mode, isA<NormalScanMode>());
  });

  testWidgets('режим привязки: скан коробки привязывает и завершает режим', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-bind-button')));
    await tester.pumpAndSettle();
    expect(env.scan.mode, isA<BindingScanMode>());
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('item-find-button')),
          )
          .onPressed,
      isNull,
    );

    env.scanner.scan('B-2');
    await tester.pump();
    await tester.pumpAndSettle();
    final Item bound = env.store.itemById(env.item.id)!;
    expect(bound.boxId, env.boxOther.id);
    expect(bound.anchorId, isNull);
    expect(find.textContaining('Bound to box'), findsOneWidget);
    expect(env.scan.mode, isA<NormalScanMode>());
  });

  testWidgets('режим привязки: скан якоря спрашивает подтверждение', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-bind-button')));
    await tester.pumpAndSettle();

    env.scanner.scan('G-C');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Bind to anchor?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(env.store.itemById(env.item.id)!.anchorId, isNull);
    expect(env.scan.mode, isA<BindingScanMode>());

    env.scanner.scan('G-B');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Bind to anchor?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Bind').last);
    await tester.pumpAndSettle();
    final Item bound = env.store.itemById(env.item.id)!;
    expect(bound.anchorId, env.anchorB.id);
    expect(bound.boxId, isNull);
    expect(env.scan.mode, isA<NormalScanMode>());
  });

  testWidgets('режим привязки: незнакомая метка → новая коробка → привязка', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-bind-button')));
    await tester.pumpAndSettle();

    env.scanner.scan('NEW-1');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('This is a box'), findsOneWidget);
    await tester.tap(find.text('This is a box'));
    await tester.pumpAndSettle();
    expect(find.text('New box'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Fresh');
    await tester.pumpAndSettle();
    final Box? created = env.store.boxByNfcUid('NEW-1');
    expect(created, isNotNull);
    expect(env.store.itemById(env.item.id)!.boxId, created!.id);
    expect(env.scan.mode, isA<NormalScanMode>());

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Fresh'), findsWidgets);
  });

  testWidgets('режим привязки: вернулись без имени — режим продолжается', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-bind-button')));
    await tester.pumpAndSettle();
    env.scanner.scan('NEW-2');
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.tap(find.text('This is an anchor'));
    await tester.pumpAndSettle();
    expect(find.text('New anchor'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(env.store.itemById(env.item.id)!.boxId, env.boxTarget.id);
    expect(env.scan.mode, isA<BindingScanMode>());
  });

  testWidgets('определение соседей: статусы, лог и добавление', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, NeighborsPage(anchorId: env.anchorA.id)),
    );
    await tester.pumpAndSettle();
    expect(env.scan.isPaused, isTrue);
    expect(
      find.byKey(const ValueKey<String>('nfc-status-strip')),
      findsOneWidget,
    );
    Icon statusOf(String anchorId) => tester.widget<Icon>(
      find.byKey(ValueKey<String>('neighbor-status-$anchorId')),
    );
    expect(statusOf(env.anchorB.id).icon, Icons.help_outline);

    await tester.tap(
      find.byKey(const ValueKey<String>('neighbors-start-button')),
    );
    await tester.pumpAndSettle();
    expect(env.scan.isPaused, isFalse);
    expect(find.text('Finish defining neighbors'), findsOneWidget);

    env.scanner.scan('G-B');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(statusOf(env.anchorB.id).icon, Icons.check);
    expect(find.textContaining('confirmed'), findsOneWidget);

    env.scanner.scan('G-C');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(statusOf(env.anchorC.id).icon, Icons.add);
    expect(
      env.store.anchorById(env.anchorA.id)!.neighborIds,
      contains(env.anchorC.id),
    );
    expect(
      env.store.anchorById(env.anchorC.id)!.neighborIds,
      contains(env.anchorA.id),
    );

    env.scanner.scan('B-3');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.textContaining('no anchor'), findsOneWidget);

    env.scanner.scan('UNKNOWN');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.textContaining('unknown tag'), findsOneWidget);

    env.scanner.scan('G-A');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.textContaining('reading itself'), findsOneWidget);
    expect(
      env.store.anchorById(env.anchorA.id)!.neighborIds,
      isNot(contains(env.anchorA.id)),
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('neighbors-finish-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Start defining neighbors'), findsOneWidget);
    expect(find.textContaining('confirmed'), findsOneWidget);
    expect(env.scan.isPaused, isTrue);
  });

  testWidgets('черновик новой сущности на паузе, существующая карточка — нет', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, const EntityPage(newKind: EntityKind.item)),
    );
    await tester.pumpAndSettle();
    expect(env.scan.isPaused, isTrue);

    await tester.enterText(find.byType(TextField).first, 'Boots');
    await tester.pumpAndSettle();
    expect(env.scan.isPaused, isFalse);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();
    expect(env.scan.isPaused, isFalse);
  });

  testWidgets(
    'уход с экрана соседей во время определения спрашивает подтверждение',
    (WidgetTester tester) async {
      final _Env env = _Env();
      addTearDown(env.dispose);

      await tester.pumpWidget(
        _wrapWithRoute(
          env.store,
          env.scan,
          NeighborsPage(anchorId: env.anchorA.id),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('neighbors-start-button')),
      );
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Stop defining neighbors?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(env.scan.mode, isA<NeighborsScanMode>());

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Stop'));
      await tester.pumpAndSettle();
      expect(find.byType(NeighborsPage), findsNothing);
      expect(env.scan.mode, isA<NormalScanMode>());
    },
  );

  testWidgets('обычный скан открывает карточку коробки', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppSettings>(create: (_) => AppSettings()),
          ChangeNotifierProvider<CatalogStore>.value(value: env.store),
          ChangeNotifierProvider<ScanController>.value(value: env.scan),
          Provider<AppStorage>.value(
            value: AppStorage(root: Directory.systemTemp.path, onSd: false),
          ),
        ],
        child: const KatalogizatorApp(),
      ),
    );
    await tester.pumpAndSettle();

    env.scanner.scan('B-1');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Open catalog'), findsOneWidget);
    expect(find.text('Winter'), findsWidgets);
  });

  testWidgets('обычный скан незнакомой метки: меню и новая коробка', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppSettings>(create: (_) => AppSettings()),
          ChangeNotifierProvider<CatalogStore>.value(value: env.store),
          ChangeNotifierProvider<ScanController>.value(value: env.scan),
          Provider<AppStorage>.value(
            value: AppStorage(root: Directory.systemTemp.path, onSd: false),
          ),
        ],
        child: const KatalogizatorApp(),
      ),
    );
    await tester.pumpAndSettle();

    env.scanner.scan('UNKNOWN-1');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('This is a box'), findsOneWidget);
    await tester.tap(find.text('This is a box'));
    await tester.pumpAndSettle();
    expect(find.text('New box'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Brand new');
    await tester.pumpAndSettle();
    expect(env.store.boxByNfcUid('UNKNOWN-1')?.name, 'Brand new');
  });
}
