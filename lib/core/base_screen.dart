import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/nfc/nfc_scanner.dart';
import '../data/nfc/scan_controller.dart';
import '../data/nfc/scan_mode.dart';
import '../l10n/app_localizations.dart';
import 'theme.dart';

/// Общий каркас экрана: AppBar с заголовком, кнопками и строкой состояния NFC.
///
/// Строка показывает доступность NFC, паузу сканирования и текущий режим.
/// Все экраны приложения строятся на этом каркасе, поэтому состояние NFC видно
/// на каждом экране.
class BaseScreen extends StatelessWidget {
  const BaseScreen({
    super.key,
    required this.title,
    required this.body,
    this.actions,
  });

  /// Заголовок экрана; может быть составным виджетом (например, с иконкой).
  final Widget title;

  /// Содержимое экрана.
  final Widget body;

  /// Кнопки в AppBar.
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: title,
        actions: actions,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(_NfcStatusStrip.height),
          child: _NfcStatusStrip(),
        ),
      ),
      body: body,
    );
  }
}

/// Строка состояния NFC в шапке: иконка, цветной кружок, статус и режим.
class _NfcStatusStrip extends StatelessWidget {
  const _NfcStatusStrip();

  /// Высота строки.
  static const double height = 32;

  /// Размер цветного кружка.
  static const double _dotSize = 10;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScanController scan = context.watch<ScanController>();
    final ThemeData theme = Theme.of(context);
    final TextStyle? style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final bool available = scan.availability == NfcAvailability.available;
    final Color color;
    final String status;
    if (!available) {
      color = kNfcUnavailableColor;
      status = l10n.nfcStatusUnavailable;
    } else if (scan.isPaused) {
      color = kNfcPausedColor;
      status = l10n.nfcStatusPaused;
    } else {
      color = kNfcActiveColor;
      status = l10n.nfcStatusActive;
    }
    return SizedBox(
      key: const ValueKey<String>('nfc-status-strip'),
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.nfc,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Container(
              key: const ValueKey<String>('nfc-status-dot'),
              width: _dotSize,
              height: _dotSize,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(status, style: style, maxLines: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text('·', style: style),
            ),
            Expanded(
              child: Text(
                _modeLabel(l10n, scan.mode),
                style: style,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _modeLabel(AppLocalizations l10n, ScanMode mode) {
    return switch (mode) {
      NormalScanMode() => l10n.nfcModeScanning,
      SearchScanMode() => l10n.nfcModeBingo,
      NeighborsScanMode() => l10n.nfcModeNeighbors,
      BindingScanMode() => l10n.nfcModeBinding,
    };
  }
}
