import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../application/scan/scan_controller.dart';
import '../../application/scan/scan_mode.dart';
import '../../core/nfc_availability.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';

/// Общий каркас экрана: AppBar с заголовком, кнопками и строкой состояния NFC.
///
/// Строка показывает доступность NFC, паузу сканирования и текущий режим.
/// Все экраны приложения строятся на этом каркасе, поэтому состояние NFC видно
/// на каждом экране.
class BaseScreen extends StatefulWidget {
  const BaseScreen({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.nfcActive = true,
  });

  /// Заголовок экрана; может быть составным виджетом (например, с иконкой).
  final Widget title;

  /// Содержимое экрана.
  final Widget body;

  /// Кнопки в AppBar.
  final List<Widget>? actions;

  /// Нужно ли на этом экране обрабатывать NFC-сканы.
  ///
  /// `false` — сканы на паузе, пока открыт экран; при уходе пауза снимается.
  /// Особые режимы поиска, быстрого выбора и соседей включают сканирование сами.
  final bool nfcActive;

  @override
  State<BaseScreen> createState() => _BaseScreenState();
}

class _BaseScreenState extends State<BaseScreen> {
  late final ScanController _scan;
  bool _pausedByScreen = false;
  bool _reconcileScheduled = false;

  @override
  void initState() {
    super.initState();
    _scan = context.read<ScanController>();
    _scheduleReconcile();
  }

  @override
  void didUpdateWidget(BaseScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.nfcActive != widget.nfcActive) {
      _scheduleReconcile();
    }
  }

  @override
  void dispose() {
    if (_pausedByScreen) {
      _pausedByScreen = false;
      final ScanController scan = _scan;
      WidgetsBinding.instance.addPostFrameCallback((_) => scan.resume());
    }
    super.dispose();
  }

  /// Пауза меняет состояние провайдера, поэтому применяем её после кадра:
  /// иначе notifyListeners из initState/didUpdateWidget попадёт в сборку.
  void _scheduleReconcile() {
    if (_reconcileScheduled) {
      return;
    }
    _reconcileScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reconcileScheduled = false;
      if (!mounted) {
        return;
      }
      _reconcile();
    });
  }

  void _reconcile() {
    final bool shouldPause = !widget.nfcActive;
    if (shouldPause == _pausedByScreen) {
      return;
    }
    _pausedByScreen = shouldPause;
    if (shouldPause) {
      _scan.pause();
    } else {
      _scan.resume();
    }
  }

  /// Возвращает на главный экран — корневой маршрут приложения.
  void _goHome() {
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    final bool showHome =
        route != null &&
        !route.isFirst &&
        route.popDisposition == RoutePopDisposition.pop;
    return Scaffold(
      appBar: AppBar(
        title: widget.title,
        actions: <Widget>[
          ...?widget.actions,
          if (showHome)
            IconButton(
              key: const ValueKey<String>('home-action'),
              tooltip: l10n.homeAction,
              icon: const Icon(Icons.home_outlined),
              onPressed: _goHome,
            ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(_NfcStatusStrip.height),
          child: _NfcStatusStrip(),
        ),
      ),
      body: widget.body,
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
    final String text;
    if (!available) {
      color = kNfcUnavailableColor;
      text = l10n.nfcStatusUnavailable;
    } else {
      color = scan.isPaused ? kNfcPausedColor : kNfcActiveColor;
      text = _modeLabel(l10n, scan.mode);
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
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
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
      QuickScanMode() => l10n.nfcModeBinding,
      SetTagScanMode() => l10n.nfcTagInstallMode,
    };
  }
}
