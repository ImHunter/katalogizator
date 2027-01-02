import 'package:material_ui/material_ui.dart';

/// Сколько последних записей хранит журнал сканов.
const int kScanLogMaxEntries = 20;

/// Максимальная высота ограниченного журнала сканов.
const double kScanLogMaxHeight = 160;

/// Оставляет в журнале последние [kScanLogMaxEntries] записей.
void trimScanLog(List<Object> entries) {
  if (entries.length > kScanLogMaxEntries) {
    entries.removeRange(kScanLogMaxEntries, entries.length);
  }
}

/// Журнал сканов ограниченной высоты с собственной прокруткой.
class ScanLogBox extends StatefulWidget {
  const ScanLogBox({
    super.key,
    required this.children,
    this.maxHeight = kScanLogMaxHeight,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  });

  /// Строки журнала; новые записи обычно находятся сверху.
  final List<Widget> children;

  /// Высота, после которой журнал начинает прокручиваться.
  final double maxHeight;

  /// Отступы внутри журнала.
  final EdgeInsetsGeometry padding;

  @override
  State<ScanLogBox> createState() => _ScanLogBoxState();
}

class _ScanLogBoxState extends State<ScanLogBox> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: widget.maxHeight),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Scrollbar(
        controller: _controller,
        thumbVisibility: true,
        child: ListView(
          controller: _controller,
          shrinkWrap: true,
          padding: widget.padding,
          children: widget.children,
        ),
      ),
    );
  }
}
