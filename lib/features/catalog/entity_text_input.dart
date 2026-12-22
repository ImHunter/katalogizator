import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// Показывает диалог ввода одной строки и возвращает результат.
Future<String?> showEntityTextInput(
  BuildContext context, {
  required String title,
  String initial = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (BuildContext dialogContext) =>
        _EntityTextInputDialog(title: title, initial: initial),
  );
}

/// Диалог ввода строки. Контроллер живёт в состоянии диалога и освобождается
/// вместе с ним — иначе поле обращается к уже освобождённому контроллеру.
class _EntityTextInputDialog extends StatefulWidget {
  const _EntityTextInputDialog({required this.title, required this.initial});

  final String title;
  final String initial;

  @override
  State<_EntityTextInputDialog> createState() => _EntityTextInputDialogState();
}

class _EntityTextInputDialogState extends State<_EntityTextInputDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(border: OutlineInputBorder()),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
