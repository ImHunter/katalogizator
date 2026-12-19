import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('EULA встроена в приложение и доступна для показа', (
    WidgetTester tester,
  ) async {
    final String eula = await rootBundle.loadString('EULA.md');

    expect(eula, contains('Sergey Dolinin'));
    expect(eula, contains('декомпилировать'));
  });
}
