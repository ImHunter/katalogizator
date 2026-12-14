/// Приводит UID метки к каноническому виду `04:A2:7B:1C`.
///
/// На вход может прийти hex-строка платформы с разделителями или без них
/// (или `unknown`, если платформа UID не отдала). Непустой результат — строка
/// байтов в верхнем регистре через двоеточие; пустая строка — UID непригоден.
String formatNfcUid(String raw) {
  final String hex = raw.replaceAll(RegExp(r'[^0-9A-Fa-f]'), '').toUpperCase();
  if (hex.isEmpty || hex.length.isOdd) {
    return '';
  }
  final List<String> bytes = <String>[];
  for (int i = 0; i < hex.length; i += 2) {
    bytes.add(hex.substring(i, i + 2));
  }
  return bytes.join(':');
}
