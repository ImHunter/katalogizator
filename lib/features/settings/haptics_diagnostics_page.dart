import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/base_screen.dart';
import '../../core/haptics_diagnostics.dart';
import '../../l10n/app_localizations.dart';

/// Диагностический экран вибромотора: сырые паттерны без NFC и логики поиска.
class HapticsDiagnosticsPage extends StatefulWidget {
  const HapticsDiagnosticsPage({super.key});

  @override
  State<HapticsDiagnosticsPage> createState() => _HapticsDiagnosticsPageState();
}

class _HapticsDiagnosticsPageState extends State<HapticsDiagnosticsPage> {
  HapticsCapabilities? _capabilities;
  bool _loading = true;
  bool _loadFailed = false;
  bool _explicitAmplitude = false;
  bool _cancelBefore = false;
  String _usage = 'default';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    unawaited(_stop());
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final HapticsCapabilities capabilities =
          await HapticsDiagnostics.capabilities();
      if (!mounted) {
        return;
      }
      setState(() {
        _capabilities = capabilities;
        _loading = false;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _play(List<int> timings) async {
    final List<int>? amplitudes = _explicitAmplitude
        ? <int>[for (int i = 0; i < timings.length; i++) i.isEven ? 0 : 255]
        : null;
    try {
      await HapticsDiagnostics.playRaw(
        timings: timings,
        amplitudes: amplitudes,
        usage: _usage == 'default' ? null : _usage,
        cancelBefore: _cancelBefore,
      );
    } on Object {
      if (!mounted) {
        return;
      }
      final AppLocalizations l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.hapticsPlayError)));
    }
  }

  Future<void> _stop() async {
    try {
      await HapticsDiagnostics.cancel();
    } on Object {
      // Диагностический экран не должен падать, если канал недоступен.
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final HapticsCapabilities? capabilities = _capabilities;
    final bool hasVibrator = capabilities?.hasVibrator ?? false;
    final bool canPlay =
        !_loading && !_loadFailed && capabilities != null && hasVibrator;

    return BaseScreen(
      nfcActive: false,
      title: Text(l10n.hapticsDiagnosticsTitle),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_loadFailed) ...<Widget>[
            Text(l10n.hapticsLoadError, style: theme.textTheme.bodyLarge),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const ValueKey<String>('haptics-diagnostics-retry'),
                onPressed: _load,
                child: Text(l10n.retry),
              ),
            ),
          ],
          if (capabilities != null) ...<Widget>[
            SelectableText(
              'model: ${capabilities.model}\n'
              'android: ${capabilities.androidRelease}\n'
              'sdkInt: ${capabilities.sdkInt}\n'
              'hasVibrator: ${capabilities.hasVibrator}\n'
              'hasAmplitudeControl: ${capabilities.hasAmplitudeControl}\n'
              'HAPTIC_FEEDBACK_ENABLED: '
              '${capabilities.systemHapticsEnabled}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
              ),
            ),
            if (!hasVibrator) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                l10n.hapticsNoVibrator,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            SwitchListTile(
              key: const ValueKey<String>('haptics-explicit-amplitude'),
              title: Text(l10n.hapticsExplicitAmplitude),
              value: _explicitAmplitude,
              onChanged: canPlay
                  ? (bool value) => setState(() => _explicitAmplitude = value)
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.hapticsUsage, style: theme.textTheme.bodySmall),
                  DropdownButton<String>(
                    key: const ValueKey<String>('haptics-usage'),
                    value: _usage,
                    isExpanded: true,
                    onChanged: canPlay
                        ? (String? value) {
                            if (value != null) {
                              setState(() => _usage = value);
                            }
                          }
                        : null,
                    items: <DropdownMenuItem<String>>[
                      DropdownMenuItem<String>(
                        value: 'default',
                        child: Text(l10n.hapticsUsageDefault),
                      ),
                      DropdownMenuItem<String>(
                        value: 'alarm',
                        child: Text(l10n.hapticsUsageAlarm),
                      ),
                      DropdownMenuItem<String>(
                        value: 'notification',
                        child: Text(l10n.hapticsUsageNotification),
                      ),
                      DropdownMenuItem<String>(
                        value: 'accessibility',
                        child: Text(l10n.hapticsUsageAccessibility),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SwitchListTile(
              key: const ValueKey<String>('haptics-cancel-before'),
              title: Text(l10n.hapticsCancelBefore),
              value: _cancelBefore,
              onChanged: canPlay
                  ? (bool value) => setState(() => _cancelBefore = value)
                  : null,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                FilledButton.tonal(
                  key: const ValueKey<String>('haptics-pattern-tick'),
                  onPressed: canPlay ? () => _play(<int>[0, 30]) : null,
                  child: Text(l10n.hapticsPatternTick),
                ),
                FilledButton.tonal(
                  key: const ValueKey<String>('haptics-pattern-long'),
                  onPressed: canPlay ? () => _play(<int>[0, 1000]) : null,
                  child: Text(l10n.hapticsPatternLong),
                ),
                FilledButton.tonal(
                  key: const ValueKey<String>('haptics-pattern-double'),
                  onPressed: canPlay
                      ? () => _play(<int>[0, 200, 400, 200])
                      : null,
                  child: Text(l10n.hapticsPatternDouble),
                ),
                FilledButton.tonal(
                  key: const ValueKey<String>('haptics-pattern-triple'),
                  onPressed: canPlay
                      ? () => _play(<int>[0, 200, 200, 200, 200, 200])
                      : null,
                  child: Text(l10n.hapticsPatternTriple),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: const ValueKey<String>('haptics-stop'),
                onPressed: canPlay ? _stop : null,
                icon: const Icon(Icons.stop),
                label: Text(l10n.hapticsStop),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
