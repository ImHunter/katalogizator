import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:katalogizator/features/catalog/new_entity_flow.dart';
import 'package:katalogizator/features/catalog/new_entity_sheet.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

import 'support/fake_nfc_scanner.dart';

class _Env {
  final CatalogStore store = CatalogStore();
  final FakeNfcScanner scanner = FakeNfcScanner();
  late final ScanController scan = ScanController(
    scanner: scanner,
    store: store,
  );

  void dispose() {
    scan.dispose();
    scanner.close();
  }
}

Widget _wrap(_Env env, Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CatalogStore>.value(value: env.store),
      ChangeNotifierProvider<ScanController>.value(value: env.scan),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

Widget _createButton(
  _Env env, {
  required EntityKind kind,
  String? nfcUid,
  String? anchorId,
  String? boxId,
  bool allowChooseExisting = false,
  ValueChanged<Entity?>? onResult,
}) {
  return _wrap(
    env,
    Builder(
      builder: (BuildContext context) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () async {
              final Entity? created = await createEntityWithDialog(
                context,
                kind: kind,
                nfcUid: nfcUid,
                anchorId: anchorId,
                boxId: boxId,
                allowChooseExisting: allowChooseExisting,
              );
              onResult?.call(created);
            },
            child: const Text('create'),
          ),
        ),
      ),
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
                  picked = await showNewTagMenu(context, uid: 'T-UNKNOWN');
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

    expect(find.text('Unknown tag'), findsOneWidget);
    expect(
      find.text(
        "This tag isn't linked to anything yet. "
        'Choose how to handle the new tag.',
      ),
      findsOneWidget,
    );
    expect(find.text('Tag: T-UNKNOWN'), findsOneWidget);
    expect(find.text('Box'), findsOneWidget);
    expect(
      find.text('Create a new box or link it to an existing one'),
      findsOneWidget,
    );
    expect(find.text('Anchor'), findsOneWidget);
    expect(
      find.text('Create a new anchor or link it to an existing one'),
      findsOneWidget,
    );
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Box'));
    await tester.pumpAndSettle();

    expect(picked, EntityKind.box);
  });

  testWidgets('новая коробка: диалог названия, затем NFC-код скана', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    Entity? created;
    await tester.pumpWidget(
      _createButton(
        env,
        kind: EntityKind.box,
        nfcUid: 'T-1',
        onResult: (Entity? value) => created = value,
      ),
    );

    await tester.tap(find.text('create'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('New box'), findsOneWidget);
    expect(env.scan.isPaused, isTrue);
    final TextField field = tester.widget<TextField>(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
    );
    expect(field.textCapitalization, TextCapitalization.sentences);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
          .onPressed,
      isNull,
    );

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Коробка 12',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(env.scan.isPaused, isFalse);
    expect(env.store.boxes, hasLength(1));
    expect(env.store.boxes.single.name, 'Коробка 12');
    expect(env.store.boxes.single.nfcUid, 'T-1');
    expect(created?.id, env.store.boxes.single.id);
    expect(find.text('Choose'), findsNothing);
  });

  testWidgets('новый якорь заводится через диалог без NFC', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    await tester.pumpWidget(_createButton(env, kind: EntityKind.anchor));

    await tester.tap(find.text('create'));
    await tester.pumpAndSettle();
    expect(find.text('New anchor'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Левый отсек',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(env.store.anchors, hasLength(1));
    expect(env.store.anchors.single.name, 'Левый отсек');
    expect(env.store.anchors.single.nfcUid, isNull);
    expect(env.scan.isPaused, isFalse);
    expect(find.text('Choose'), findsNothing);
  });

  testWidgets('«Выбрать» привязывает метку к существующему якорю', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final Anchor existing = env.store.addAnchor(name: 'Ручной якорь');
    Entity? created;
    await tester.pumpWidget(
      _createButton(
        env,
        kind: EntityKind.anchor,
        nfcUid: 'T-9',
        allowChooseExisting: true,
        onResult: (Entity? value) => created = value,
      ),
    );

    await tester.tap(find.text('create'));
    await tester.pumpAndSettle();
    expect(find.text('New anchor'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Choose'));
    await tester.pumpAndSettle();

    expect(find.text('Choose anchor'), findsOneWidget);
    expect(find.text('Ручной якорь'), findsOneWidget);
    await tester.tap(find.text('Ручной якорь'));
    await tester.pumpAndSettle();

    expect(env.store.anchors, hasLength(1));
    expect(env.store.anchors.single.id, existing.id);
    expect(env.store.anchors.single.nfcUid, 'T-9');
    expect(created?.id, existing.id);
    expect(env.scan.isPaused, isFalse);
  });

  testWidgets('«Выбрать» предлагает только якоря без метки', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    env.store.addAnchor(name: 'Занятый якорь', nfcUid: 'OLD-1');
    env.store.addAnchor(name: 'Свободный якорь');
    await tester.pumpWidget(
      _createButton(
        env,
        kind: EntityKind.anchor,
        nfcUid: 'T-10',
        allowChooseExisting: true,
      ),
    );

    await tester.tap(find.text('create'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Choose'));
    await tester.pumpAndSettle();

    expect(find.text('Свободный якорь'), findsOneWidget);
    expect(find.text('Занятый якорь'), findsNothing);
  });

  testWidgets('отмена «Выбрать» ничего не создаёт и не привязывает', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    env.store.addAnchor(name: 'Ручной якорь');
    Entity? created;
    await tester.pumpWidget(
      _createButton(
        env,
        kind: EntityKind.anchor,
        nfcUid: 'T-11',
        allowChooseExisting: true,
        onResult: (Entity? value) => created = value,
      ),
    );

    await tester.tap(find.text('create'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Choose'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(env.store.anchors, hasLength(1));
    expect(env.store.anchors.single.nfcUid, isNull);
    expect(created, isNull);
    expect(env.scan.isPaused, isFalse);
  });

  testWidgets('«Выбрать» привязывает метку к существующей коробке', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final existing = env.store.addBox(name: 'Ручная коробка');
    Entity? created;
    await tester.pumpWidget(
      _createButton(
        env,
        kind: EntityKind.box,
        nfcUid: 'T-12',
        allowChooseExisting: true,
        onResult: (Entity? value) => created = value,
      ),
    );

    await tester.tap(find.text('create'));
    await tester.pumpAndSettle();
    expect(find.text('New box'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Choose'));
    await tester.pumpAndSettle();

    expect(find.text('Choose box'), findsOneWidget);
    expect(find.text('Ручная коробка'), findsOneWidget);
    await tester.tap(find.text('Ручная коробка'));
    await tester.pumpAndSettle();

    expect(env.store.boxes, hasLength(1));
    expect(env.store.boxes.single.id, existing.id);
    expect(env.store.boxes.single.nfcUid, 'T-12');
    expect(created?.id, existing.id);
    expect(env.scan.isPaused, isFalse);
  });

  testWidgets('«Выбрать» предлагает только коробки без метки', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    env.store.addBox(name: 'Занятая коробка', nfcUid: 'OLD-B');
    env.store.addBox(name: 'Свободная коробка');
    await tester.pumpWidget(
      _createButton(
        env,
        kind: EntityKind.box,
        nfcUid: 'T-13',
        allowChooseExisting: true,
      ),
    );

    await tester.tap(find.text('create'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Choose'));
    await tester.pumpAndSettle();

    expect(find.text('Свободная коробка'), findsOneWidget);
    expect(find.text('Занятая коробка'), findsNothing);
  });

  testWidgets('без якорей без метки кнопка «Выбрать» неактивна', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    env.store.addAnchor(name: 'Занятый якорь', nfcUid: 'OLD-1');
    await tester.pumpWidget(
      _createButton(
        env,
        kind: EntityKind.anchor,
        nfcUid: 'T-14',
        allowChooseExisting: true,
      ),
    );

    await tester.tap(find.text('create'));
    await tester.pumpAndSettle();

    final TextButton choose = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Choose'),
    );
    expect(choose.onPressed, isNull);
  });

  testWidgets('без коробок без метки кнопка «Выбрать» неактивна', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    env.store.addBox(name: 'Занятая коробка', nfcUid: 'OLD-2');
    await tester.pumpWidget(
      _createButton(
        env,
        kind: EntityKind.box,
        nfcUid: 'T-15',
        allowChooseExisting: true,
      ),
    );

    await tester.tap(find.text('create'));
    await tester.pumpAndSettle();

    final TextButton choose = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Choose'),
    );
    expect(choose.onPressed, isNull);
  });

  testWidgets('отмена диалога названия ничего не создаёт', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    Entity? created;
    await tester.pumpWidget(
      _createButton(
        env,
        kind: EntityKind.item,
        onResult: (Entity? value) => created = value,
      ),
    );

    await tester.tap(find.text('create'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Черновик',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    expect(env.store.items, isEmpty);
    expect(created, isNull);
    expect(env.scan.isPaused, isFalse);
  });

  testWidgets('новая вещь из каталога якоря получает этот якорь', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final Anchor anchor = env.store.addAnchor(name: 'Якорь');
    await tester.pumpWidget(
      _createButton(env, kind: EntityKind.item, anchorId: anchor.id),
    );

    await tester.tap(find.text('create'));
    await tester.pumpAndSettle();
    expect(find.text('New item'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Кеды',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(env.store.items.single.name, 'Кеды');
    expect(env.store.items.single.anchorId, anchor.id);
    expect(env.store.items.single.boxId, isNull);
  });
}
