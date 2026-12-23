import 'package:material_ui/material_ui.dart';

/// Текст, который по тапу превращается в поле ввода.
class EntityEditableText extends StatefulWidget {
  const EntityEditableText({
    super.key,
    required this.value,
    required this.onChanged,
    this.style,
    this.hintText,
    this.textCapitalization = TextCapitalization.none,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final TextStyle? style;

  /// Подсказка, показываемая вместо пустого значения.
  ///
  /// По тапу она так же превращается в поле ввода, поэтому отсутствие
  /// описания не требует открывать отдельный диалог.
  final String? hintText;

  /// Автоматическая капитализация вводимого названия.
  final TextCapitalization textCapitalization;

  @override
  State<EntityEditableText> createState() => _EntityEditableTextState();
}

class _EntityEditableTextState extends State<EntityEditableText> {
  bool _editing = false;
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing) {
        _commit();
      }
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _commit() {
    if (!_editing) {
      return;
    }
    final String value = _controller.text;
    setState(() => _editing = false);
    if (value != widget.value) {
      widget.onChanged(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_editing) {
      final bool isEmpty = widget.value.isEmpty;
      final Color hintColor = Theme.of(context).colorScheme.onSurfaceVariant;
      final TextStyle baseStyle =
          widget.style ?? DefaultTextStyle.of(context).style;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _controller.text = widget.value;
          setState(() => _editing = true);
          _focus.requestFocus();
        },
        child: Text(
          isEmpty ? (widget.hintText ?? '') : widget.value,
          style: isEmpty ? baseStyle.copyWith(color: hintColor) : widget.style,
        ),
      );
    }
    return TextField(
      controller: _controller,
      focusNode: _focus,
      style: widget.style,
      autofocus: true,
      textCapitalization: widget.textCapitalization,
      maxLines: null,
      onTapOutside: (_) => _focus.unfocus(),
      onSubmitted: (_) => _commit(),
      decoration: InputDecoration(isDense: true, hintText: widget.hintText),
    );
  }
}
