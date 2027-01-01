import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/core/settings/settings_storage.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/db/app_database.dart' show AppDatabase;
import 'package:katalogizator/data/db/catalog_persistence.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/item_photo.dart';
import 'package:katalogizator/data/photo_service.dart';
import 'package:katalogizator/features/catalog/entity_card.dart';
import 'package:katalogizator/features/catalog/entity_photo_gallery.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

/// Выбор файла без плагина: всегда один и тот же путь.
class _FakePicker implements PhotoPicker {
  @override
  Future<String?> pick(PhotoSource source) async => '/tmp/a.jpg';
}

/// Обработка без плагина: отдаём заранее заданный черновик.
class _FakeProcessor implements PhotoProcessor {
  @override
  Future<PhotoDraft> process(
    String sourcePath, {
    required PhotoSource source,
    required PhotoStorageMode mode,
  }) async {
    return PhotoDraft(
      bytes: Uint8List.fromList(<int>[1, 2, 3]),
      origin: PhotoOrigin.gallery,
    );
  }
}

/// Путь картинки, которую карточка показывает крупно.
String _largePhotoPath(WidgetTester tester) {
  final Image image = tester.widget<Image>(find.byType(Image).first);
  return (image.image as FileImage).file.path;
}

Widget _wrap(CatalogStore store, Widget child, {Locale? locale}) {
  return MultiProvider(
    providers: <ChangeNotifierProvider<CatalogStore>>[
      ChangeNotifierProvider<CatalogStore>.value(value: store),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  late CatalogStore store;
  late Anchor anchor;

  setUp(() {
    store = CatalogStore();
    anchor = store.addAnchor(name: 'Левый отсек', nfcUid: 'A-1');
  });

  testWidgets('карточка показывает наименование и подсказку описания', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    expect(find.text('Левый отсек'), findsOneWidget);
    expect(find.text('add description'), findsOneWidget);
  });

  testWidgets('название сохраняется после завершения ввода', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Левый отсек'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Новый отсек');
    await tester.pump();

    expect(store.anchorById(anchor.id)!.name, 'Левый отсек');

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(store.anchorById(anchor.id)!.name, 'Новый отсек');
  });

  testWidgets('описание вводится прямо в карточке без диалога', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('add description'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    await tester.enterText(find.byType(TextField).last, 'Верхняя полка');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(store.anchorById(anchor.id)!.description, 'Верхняя полка');
    expect(find.text('Верхняя полка'), findsOneWidget);
  });

  testWidgets('описание вводится в карточках вещи, коробки и якоря', (
    WidgetTester tester,
  ) async {
    final Item item = store.addItem(name: 'Кеды');
    final Box box = store.addBox(name: 'Коробка');
    final List<(Entity, String)> entities = <(Entity, String)>[
      (item, 'Описание вещи'),
      (box, 'Описание коробки'),
      (anchor, 'Описание якоря'),
    ];

    for (final (Entity entity, String description) in entities) {
      await tester.pumpWidget(_wrap(store, EntityCard(entityId: entity.id)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('add description'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, description);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(store.entityById(entity.id)!.description, description);
    }
  });

  testWidgets('«Добавить фото» добавляет фото через выбранный источник', (
    WidgetTester tester,
  ) async {
    final PhotoService service = PhotoService(
      picker: _FakePicker(),
      processor: _FakeProcessor(),
    );

    await tester.pumpWidget(
      _wrap(store, EntityCard(entityId: anchor.id, photoService: service)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add_a_photo_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);

    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();

    expect(store.anchorById(anchor.id)!.photos, hasLength(1));
    expect(store.anchorById(anchor.id)!.photos.single.isInDatabase, isTrue);
  });

  testWidgets('«Добавить фото» без сервиса сообщает, что работа с фото позже', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add_a_photo_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Photo editing is coming later'), findsOneWidget);
  });

  testWidgets('фото сущности попадают в карусель', (WidgetTester tester) async {
    store.addPhoto(anchor.id, path: 'photos/anchor.jpg');

    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    // Главное фото и миниатюра: два Image; файла нет, поэтому рисуется заглушка.
    expect(find.byType(Image), findsNWidgets(2));
    expect(find.byIcon(Icons.add_a_photo_outlined), findsOneWidget);
  });

  testWidgets('заголовок блока фото показывает количество и обновляется', (
    WidgetTester tester,
  ) async {
    final PhotoService service = PhotoService(
      picker: _FakePicker(),
      processor: _FakeProcessor(),
    );

    await tester.pumpWidget(
      _wrap(
        store,
        EntityCard(entityId: anchor.id, photoService: service),
        locale: const Locale('ru'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Фото: (нет)'), findsOneWidget);
    expect(find.text('Добавить фото'), findsOneWidget);

    await tester.tap(find.text('Добавить фото'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Галерея'));
    await tester.pumpAndSettle();

    expect(store.anchorById(anchor.id)!.photos, hasLength(1));
    expect(find.text('Фото: 1'), findsOneWidget);
    expect(find.text('Фото: (нет)'), findsNothing);

    store.addPhoto(anchor.id, path: 'photos/b.jpg');
    await tester.pump();
    expect(find.text('Фото: 2'), findsOneWidget);

    await tester.longPress(find.byType(Image).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить фото'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Удалить'));
    await tester.pumpAndSettle();

    expect(store.anchorById(anchor.id)!.photos, hasLength(1));
    expect(find.text('Фото: 1'), findsOneWidget);
  });

  testWidgets('при открытии крупно главное, тап по миниатюре меняет крупное', (
    WidgetTester tester,
  ) async {
    store.addPhoto(anchor.id, path: 'photos/a.jpg');
    store.addPhoto(anchor.id, path: 'photos/b.jpg');

    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    // Открыли карточку — крупно главное (номер 0).
    expect(_largePhotoPath(tester), endsWith('photos/a.jpg'));

    // Тап по второй миниатюре показывает её крупно, главное не меняется.
    await tester.ensureVisible(find.byType(Image).at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Image).at(2));
    await tester.pumpAndSettle();

    expect(_largePhotoPath(tester), endsWith('photos/b.jpg'));
    expect(store.anchorById(anchor.id)!.defaultPhoto?.path, 'photos/a.jpg');
  });

  testWidgets('описание не затирает изменённое название', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    // Меняем название, но не подтверждаем ввод.
    await tester.tap(find.text('Левый отсек'));
    await tester.pumpAndSettle();
    final TextField nameField = tester.widget<TextField>(
      find.byType(TextField).first,
    );
    expect(nameField.textCapitalization, TextCapitalization.sentences);
    await tester.enterText(find.byType(TextField).first, 'Новый отсек');
    await tester.pumpAndSettle();

    // Переходим к описанию: фокус теряется, название фиксируется.
    await tester.tap(find.text('add description'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Верхняя полка');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(store.anchorById(anchor.id)!.name, 'Новый отсек');
    expect(store.anchorById(anchor.id)!.description, 'Верхняя полка');
  });

  testWidgets('описание фото выводится под главным и правится без диалога', (
    WidgetTester tester,
  ) async {
    store.addPhoto(anchor.id, path: 'photos/a.jpg');

    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    // Пока описания нет, под главным фото видна подсказка.
    expect(find.text('Photo caption'), findsOneWidget);

    await tester.ensureVisible(find.text('Photo caption'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Photo caption'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    await tester.enterText(find.byType(TextField).last, 'чек');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(store.anchorById(anchor.id)!.photos.single.caption, 'чек');
    expect(find.text('чек'), findsOneWidget);
  });

  testWidgets('описание фото относится к выбранной фотографии', (
    WidgetTester tester,
  ) async {
    store.addPhoto(anchor.id, path: 'photos/a.jpg', caption: 'чек');
    store.addPhoto(anchor.id, path: 'photos/b.jpg', caption: 'вид сбоку');

    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    expect(find.text('чек'), findsOneWidget);
    expect(find.text('вид сбоку'), findsNothing);

    await tester.ensureVisible(find.byType(Image).at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Image).at(2));
    await tester.pumpAndSettle();

    expect(find.text('вид сбоку'), findsOneWidget);
    expect(find.text('чек'), findsNothing);
  });

  testWidgets('описание фото можно очистить', (WidgetTester tester) async {
    store.addPhoto(anchor.id, path: 'photos/a.jpg', caption: 'чек');

    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('чек'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('чек'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(store.anchorById(anchor.id)!.photos.single.caption, isEmpty);
    expect(find.text('Photo caption'), findsOneWidget);
  });

  testWidgets('удаление фото спрашивает подтверждение', (
    WidgetTester tester,
  ) async {
    store.addPhoto(anchor.id, path: 'photos/a.jpg');

    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    await tester.longPress(find.byType(Image).first);
    await tester.pumpAndSettle();

    final ColorScheme colors = Theme.of(
      tester.element(find.text('Delete photo')),
    ).colorScheme;
    final ListTile deleteTile = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Delete photo'),
    );
    expect(deleteTile.textColor, colors.error);
    expect(deleteTile.iconColor, colors.error);

    await tester.tap(find.text('Delete photo'));
    await tester.pumpAndSettle();

    expect(find.text('Delete photo?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(store.anchorById(anchor.id)!.photos, isEmpty);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.anchorById(anchor.id)!.photos.single.path, 'photos/a.jpg');
  });

  testWidgets('у главного фото «Сделать главным» недоступно', (
    WidgetTester tester,
  ) async {
    store.addPhoto(anchor.id, path: 'photos/a.jpg');
    store.addPhoto(anchor.id, path: 'photos/b.jpg');

    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    await tester.longPress(find.byType(Image).first);
    await tester.pumpAndSettle();

    expect(find.text('Make main'), findsOneWidget);
    expect(find.text('Replace'), findsOneWidget);
    expect(find.text('Delete photo'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Photo caption'), findsNothing);
    final ListTile mainTile = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Make main'),
    );
    expect(mainTile.enabled, isFalse);
  });

  testWidgets('у второго фото «Сделать главным» доступно и работает', (
    WidgetTester tester,
  ) async {
    store.addPhoto(anchor.id, path: 'photos/a.jpg');
    store.addPhoto(anchor.id, path: 'photos/b.jpg');

    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    // Порядок картинок: главное фото, затем миниатюры a и b.
    final Finder secondThumb = find.byType(Image).at(2);
    await tester.ensureVisible(secondThumb);
    await tester.pumpAndSettle();
    await tester.longPress(secondThumb);
    await tester.pumpAndSettle();

    final ListTile mainTile = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Make main'),
    );
    expect(mainTile.enabled, isTrue);

    await tester.tap(find.text('Make main'));
    await tester.pumpAndSettle();

    expect(store.anchorById(anchor.id)!.photos.first.path, 'photos/b.jpg');
  });

  testWidgets('фото из базы догружается при показе', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final CatalogPersistence persistence = CatalogPersistence(db);
    final CatalogStore writer = CatalogStore(persistence: persistence);
    final String itemId = writer.addItem(name: 'Кеды').id;
    final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3]);
    writer.addPhoto(itemId, bytes: bytes, origin: PhotoOrigin.camera);
    await writer.flush();

    final CatalogStore loaded = CatalogStore(persistence: persistence);
    await loaded.load();
    expect(loaded.items.single.photos.single.bytes, isNull);

    await tester.pumpWidget(_wrap(loaded, EntityCard(entityId: itemId)));
    await tester.pumpAndSettle();

    final List<Image> images = tester
        .widgetList<Image>(
          find.descendant(
            of: find.byType(EntityPhotoGallery),
            matching: find.byType(Image),
          ),
        )
        .toList();
    expect(images, isNotEmpty);
    expect(images.every((Image image) => image.image is MemoryImage), isTrue);
    expect((images.first.image as MemoryImage).bytes, bytes);
  });
}
