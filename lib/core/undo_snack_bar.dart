import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Показывает снэкбар с сообщением и кнопкой «Отменить» (FR-32).
///
/// Предыдущий снэкбар и очередь заменяются: одновременно доступна только
/// последняя отмена.
void showUndoSnackBar(
  BuildContext context, {
  required String message,
  required VoidCallback onUndo,
}) {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final String label = AppLocalizations.of(context).undo;
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      action: SnackBarAction(label: label, onPressed: onUndo),
      // Снэкбар с действием по умолчанию остаётся на экране до нажатия;
      // отмена должна быть доступна ограниченное время (FR-32).
      persist: false,
    ),
  );
}
