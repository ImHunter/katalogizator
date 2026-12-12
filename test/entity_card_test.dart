import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/features/catalog/entity_card.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

/// Путь картинки, которую карточка показывает крупно.
String _largePhotoPath(WidgetTester tester) {
  final Image image = tester.widget<Image>(find.byType(Image).first);
  return (image.image as FileImage).file.path;
}

Widget _wrap(CatalogStore store, Widget child) {
  return MultiProvider(
    providers: <ChangeNotifierProvider<CatalogStore>>[
      ChangeNotifierProvider<CatalogStore>.value(value: store),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(child: child),
      ),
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

  testWidgets('карточка показывает наименование и ссылку на описание',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    expect(find.text('Левый отсек'), findsOneWidget);
    expect(find.text('add description'), findsOneWidget);
  });

  testWidgets('описание вводится и сохраняется в сущности',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('add description'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'Верхняя полка');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(store.anchorById(anchor.id)!.description, 'Верхняя полка');
    expect(find.text('Верхняя полка'), findsOneWidget);
  });

  testWidgets('«+» без выбора фото сообщает, что работа с фото позже',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add_a_photo_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Photo editing is coming later'), findsOneWidget);
  });

  testWidgets('фото сущности попадают в карусель',
      (WidgetTester tester) async {
    store.addPhoto(anchor.id, photoPath: 'photos/anchor.jpg');

    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    // Главное фото и миниатюра: два Image; файла нет, поэтому рисуется заглушка.
    expect(find.byType(Image), findsNWidgets(2));
    expect(find.byIcon(Icons.add_a_photo_outlined), findsOneWidget);
  });

  testWidgets('при открытии крупно главное, тап по миниатюре меняет крупное',
      (WidgetTester tester) async {
    store.addPhoto(anchor.id, photoPath: 'photos/a.jpg');
    store.addPhoto(anchor.id, photoPath: 'photos/b.jpg');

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

  testWidgets('удаление фото спрашивает подтверждение',
      (WidgetTester tester) async {
    store.addPhoto(anchor.id, photoPath: 'photos/a.jpg');

    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    await tester.longPress(find.byType(Image).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete photo'));
    await tester.pumpAndSettle();

    expect(find.text('Delete photo?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(store.anchorById(anchor.id)!.photos, isEmpty);
  });

  testWidgets('у главного фото «Сделать главным» недоступно',
      (WidgetTester tester) async {
    store.addPhoto(anchor.id, photoPath: 'photos/a.jpg');
    store.addPhoto(anchor.id, photoPath: 'photos/b.jpg');

    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    await tester.longPress(find.byType(Image).first);
    await tester.pumpAndSettle();

    expect(find.text('Make main'), findsOneWidget);
    expect(find.text('Replace'), findsOneWidget);
    expect(find.text('Delete photo'), findsOneWidget);
    final ListTile mainTile =
        tester.widget<ListTile>(find.widgetWithText(ListTile, 'Make main'));
    expect(mainTile.enabled, isFalse);
  });

  testWidgets('у второго фото «Сделать главным» доступно и работает',
      (WidgetTester tester) async {
    store.addPhoto(anchor.id, photoPath: 'photos/a.jpg');
    store.addPhoto(anchor.id, photoPath: 'photos/b.jpg');

    await tester.pumpWidget(_wrap(store, EntityCard(entityId: anchor.id)));
    await tester.pumpAndSettle();

    // Порядок картинок: главное фото, затем миниатюры a и b.
    final Finder secondThumb = find.byType(Image).at(2);
    await tester.ensureVisible(secondThumb);
    await tester.pumpAndSettle();
    await tester.longPress(secondThumb);
    await tester.pumpAndSettle();

    final ListTile mainTile =
        tester.widget<ListTile>(find.widgetWithText(ListTile, 'Make main'));
    expect(mainTile.enabled, isTrue);

    await tester.tap(find.text('Make main'));
    await tester.pumpAndSettle();

    expect(
      store.anchorById(anchor.id)!.photos.first.path,
      'photos/b.jpg',
    );
  });
}
