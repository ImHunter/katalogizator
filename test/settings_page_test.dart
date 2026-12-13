import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/core/app_settings.dart';
import 'package:katalogizator/core/settings/memory_settings_storage.dart';
import 'package:katalogizator/core/settings/settings_storage.dart';
import 'package:katalogizator/features/settings/settings_page.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

void main() {
  testWidgets('режим хранения фото переключается и сохраняется',
      (WidgetTester tester) async {
    final MemorySettingsStorage storage = MemorySettingsStorage();
    final AppSettings settings = AppSettings(storage: storage);
    await settings.load();

    await tester.pumpWidget(
      ChangeNotifierProvider<AppSettings>.value(
        value: settings,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Раздел с фото ниже первого экрана — прокручиваем.
    await tester.dragUntilVisible(
      find.text('In files'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    expect(find.text('In files'), findsOneWidget);
    expect(
      find.text(
        'Old photos are not converted: the mode applies to new photos only.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('In files'));
    await tester.pumpAndSettle();
    // Сохранение идёт без ожидания; даём микротаскам выполниться.
    await tester.pump();

    expect(settings.photoStorage, PhotoStorageMode.fileSystem);
    expect(
      storage.values[SettingsStorage.photoStorageKey],
      PhotoStorageMode.fileSystem.name,
    );
  });
}
