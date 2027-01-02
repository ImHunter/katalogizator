// © 2026 Sergey Dolinin. Все права защищены.
// Условия использования: EULA.md. Лицензия: LICENSE.

/// Версия приложения, показываемая в разделе «О программе».
///
/// Совпадает с `version` из `pubspec.yaml` (проверяет `test/version_test.dart`)
/// и обновляется скриптом `tool/release.ps1`.
const String kAppVersion = '1.8.0';

/// Метка тестовой сборки; пустая — обычный релиз.
const String kAppBuildLabel = String.fromEnvironment('APP_BUILD_LABEL');

/// Короткий хеш коммита тестовой сборки; пустой — не показывается.
const String kAppBuildCommit = String.fromEnvironment('APP_BUILD_COMMIT');

/// Версия для «О программе» с меткой и коммитом тестовой сборки.
String formatAppVersion({
  String version = kAppVersion,
  String buildLabel = kAppBuildLabel,
  String commit = kAppBuildCommit,
}) {
  final String label = buildLabel.isEmpty ? version : buildLabel;
  return commit.isEmpty ? label : '$label · $commit';
}
