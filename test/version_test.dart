import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/features/settings/settings_page.dart';

void main() {
  test('версия в настройках совпадает с pubspec.yaml', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    final RegExpMatch? match = RegExp(
      r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+[0-9]+\s*$',
      multiLine: true,
    ).firstMatch(pubspec);

    expect(match, isNotNull);
    expect(kAppVersion, match!.group(1));
  });
}
