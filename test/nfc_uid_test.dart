import 'package:flutter_test/flutter_test.dart';
import 'package:katalogizator/data/nfc/nfc_uid.dart';

void main() {
  test('UID приводится к виду 04:A2:7B:1C', () {
    expect(formatNfcUid('04a27b1c'), '04:A2:7B:1C');
    expect(formatNfcUid('04:A2:7B:1C'), '04:A2:7B:1C');
    expect(formatNfcUid('04 A2 7B 1C'), '04:A2:7B:1C');
    expect(formatNfcUid('04a2:7b1c'), '04:A2:7B:1C');
  });

  test('Непригодный UID даёт пустую строку', () {
    expect(formatNfcUid(''), '');
    expect(formatNfcUid('unknown'), '');
    expect(formatNfcUid('ABC'), '');
    expect(formatNfcUid('zzz'), '');
  });
}
