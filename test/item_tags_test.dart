import 'package:flutter_test/flutter_test.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';
import 'package:katalogizator/features/catalog/item_tags.dart';
import 'package:katalogizator/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('в карточке вещи тег выбирается и снимается',
      (WidgetTester tester) async {
    final CatalogStore store = CatalogStore();
    final TagType type = store.addTagType('Сезон');
    final Tag winter = store.addTag(tagTypeId: type.id, name: 'Зимняя');
    store.addTag(tagTypeId: type.id, name: 'Летняя');
    final Item item = store.addItem(name: 'Сапоги');

    await tester.pumpWidget(
      ChangeNotifierProvider<CatalogStore>.value(
        value: store,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ItemTags(item: store.itemById(item.id)!),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No tags'), findsOneWidget);

    await tester.tap(find.text('Choose tags'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Зимняя'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.tagsOfItem(item.id).single.id, winter.id);
    expect(find.text('Зимняя'), findsOneWidget);

    await tester.tap(find.text('Choose tags'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Летняя'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Один тег на вид: «Зимняя» заменена на «Летнюю».
    expect(store.tagsOfItem(item.id).single.name, 'Летняя');
  });
}
