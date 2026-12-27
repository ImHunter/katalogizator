import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show Locale, basicLocaleListResolution;
import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/core/app_languages.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('языки в настройках совпадают с ARB и supportedLocales', () {
    final Set<String> configured = kAppLanguages
        .map((AppLanguage language) => language.code)
        .toSet();
    final Set<String> generated = AppLocalizations.supportedLocales
        .map((Locale locale) => locale.languageCode)
        .toSet();

    expect(configured, generated);
    expect(configured, <String>{
      'ru',
      'en',
      'uk',
      'kk',
      'be',
      'de',
      'fr',
      'es',
    });
  });

  test('во всех ARB одинаковый набор строк и все строки заполнены', () {
    final Map<String, dynamic> template = _readArb('en');
    final Set<String> templateKeys = _messageKeys(template);

    for (final AppLanguage language in kAppLanguages) {
      final Map<String, dynamic> arb = _readArb(language.code);
      final Set<String> keys = _messageKeys(arb);

      expect(arb['@@locale'], language.code, reason: language.code);
      expect(keys, templateKeys, reason: language.code);
      for (final String key in keys) {
        expect(
          (arb[key] as String).trim(),
          isNotEmpty,
          reason: '${language.code}.$key',
        );
      }
    }
  });

  test('неизвестный системный язык откатывается на английский', () {
    final List<Locale> supported = localesWithEnglishFallback(
      AppLocalizations.supportedLocales,
    );

    expect(supported.first, const Locale('en'));
    expect(
      supported.map((Locale locale) => locale.languageCode).toSet(),
      AppLocalizations.supportedLocales
          .map((Locale locale) => locale.languageCode)
          .toSet(),
    );
    expect(
      basicLocaleListResolution(const <Locale>[Locale('it')], supported),
      const Locale('en'),
    );
  });

  test('история изменений встроена для каждого языка', () async {
    for (final AppLanguage language in kAppLanguages) {
      final String asset = language.code == 'ru'
          ? 'CHANGELOG.md'
          : 'CHANGELOG.${language.code}.md';
      final String notes = await rootBundle.loadString(asset);

      expect(notes, contains('## [Unreleased]'), reason: asset);
      expect(notes, contains('## [1.3.0+6] - 2026-12-27'), reason: asset);
    }
  });
}

Map<String, dynamic> _readArb(String code) {
  final File file = File('lib/l10n/app_$code.arb');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

Set<String> _messageKeys(Map<String, dynamic> data) {
  return data.keys.where((String key) => !key.startsWith('@')).toSet();
}
