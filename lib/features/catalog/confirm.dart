import 'package:material_ui/material_ui.dart';

import '../../data/models/entity.dart';
import '../../l10n/app_localizations.dart';

/// Общее подтверждение удаления сущности.
///
/// Одинаково в карточке и в меню каталога: удаление каскадное, поэтому
/// спрашиваем всегда, а не только в карточке.
Future<bool> confirmEntityDeletion(BuildContext context, Entity entity) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final bool? result = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      title: Text(l10n.deleteTitle),
      content: Text(l10n.deleteMessage(entity.name)),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.deleteConfirm),
        ),
      ],
    ),
  );
  return result ?? false;
}
