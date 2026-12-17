import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// Показывает диалог ввода названия.
///
/// Возвращает обрезанное непустое название или `null`, если пользователь
/// отменил ввод. Пока диалог открыт, слово целиком набирается в одном поле —
/// клавиатура не теряет контекст после первой буквы.
Future<String?> showNameDialog(
  BuildContext context, {
  required String title,
  String? label,
  String? initial,
}) {
  return showDialog<String>(
    context: context,
    builder: (BuildContext context) =>
        NameDialog(title: title, label: label, initial: initial),
  );
}

/// Общий диалог ввода названия: одно поле с автозаглавной буквой.
class NameDialog extends StatefulWidget {
  const NameDialog({super.key, required this.title, this.label, this.initial});

  /// Заголовок диалога.
  final String title;

  /// Подпись поля; `null` — поле без подписи.
  final String? label;

  /// Начальное значение; если задано, текст выделяется целиком.
  final String? initial;

  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
  late final TextEditingController _controller;
  late String _value;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial ?? '');
    if (_controller.text.isNotEmpty) {
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    }
    _value = _controller.text;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final String name = _value.trim();
    if (name.isEmpty) {
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onChanged: (String value) => setState(() => _value = value),
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: widget.label,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _value.trim().isEmpty ? null : _submit,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
