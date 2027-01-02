import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/features/settings/haptics_diagnostics_page.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

import 'support/fake_nfc_scanner.dart';

Widget _wrap(ScanController scan) {
  return ChangeNotifierProvider<ScanController>.value(
    value: scan,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const HapticsDiagnosticsPage(),
    ),
  );
}

void main() {
  testWidgets('диагностика показывает параметры и играет сырые паттерны', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final FakeNfcScanner scanner = FakeNfcScanner();
    final ScanController scan = ScanController(scanner: scanner, store: store);
    addTearDown(scan.dispose);
    addTearDown(scanner.close);

    const MethodChannel channel = MethodChannel('katalogizator/haptics');
    final List<MethodCall> calls = <MethodCall>[];
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      calls.add(call);
      if (call.method == 'capabilities') {
        return <String, Object?>{
          'model': 'SM-A505FM',
          'androidRelease': '11',
          'sdkInt': 30,
          'hasVibrator': true,
          'hasAmplitudeControl': false,
          'systemHapticsEnabled': true,
        };
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(_wrap(scan));
    await tester.pumpAndSettle();

    expect(find.textContaining('model: SM-A505FM'), findsOneWidget);
    expect(find.textContaining('hasAmplitudeControl: false'), findsOneWidget);
    expect(
      find.textContaining('HAPTIC_FEEDBACK_ENABLED: true'),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('haptics-pattern-tick')),
    );
    await tester.pump();
    MethodCall play = calls.lastWhere((MethodCall c) => c.method == 'playRaw');
    expect(play.arguments, <String, Object>{
      'timings': <int>[0, 30],
      'cancel': false,
      'diagnostics': false,
    });

    await tester.tap(
      find.byKey(const ValueKey<String>('haptics-explicit-amplitude')),
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey<String>('haptics-cancel-before')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('haptics-usage')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alarm').last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('haptics-pattern-long')),
    );
    await tester.pump();

    play = calls.lastWhere((MethodCall c) => c.method == 'playRaw');
    expect(play.arguments, <String, Object>{
      'timings': <int>[0, 1000],
      'amplitudes': <int>[0, 255],
      'usage': 'alarm',
      'cancel': true,
      'diagnostics': false,
    });
  });
}
