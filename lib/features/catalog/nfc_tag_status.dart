import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// Строка состояния NFC-метки сущности в карточке.
///
/// Показывает UID установленной метки или «Метка не задана» и одно действие
/// «Установить». Во время ожидания метки действие становится «Отменить».
class NfcTagStatus extends StatelessWidget {
  const NfcTagStatus({
    super.key,
    required this.nfcUid,
    required this.canSet,
    required this.scanning,
    required this.onSet,
    required this.onCancel,
    required this.onTap,
  });

  /// UID установленной метки; `null` — метки нет.
  final String? nfcUid;

  /// Доступно ли сканирование (NFC включён и поддерживается).
  final bool canSet;

  /// Идёт ли сейчас ожидание метки для этой сущности.
  final bool scanning;

  /// Начать установку метки.
  final VoidCallback? onSet;

  /// Прекратить ожидание метки.
  final VoidCallback? onCancel;

  /// Открыть выбор сохранённой метки или «Без метки».
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool hasTag = nfcUid != null;
    final String label;
    if (scanning) {
      label = l10n.nfcTagInstallPrompt;
    } else if (hasTag) {
      label = l10n.nfcTagValue(nfcUid!);
    } else {
      label = l10n.nfcTagAbsent;
    }
    return ListTile(
      key: const ValueKey<String>('nfc-tag-status'),
      contentPadding: EdgeInsets.zero,
      onTap: scanning ? null : onTap,
      leading: Icon(
        Icons.nfc,
        color: hasTag || scanning ? colors.primary : colors.onSurfaceVariant,
      ),
      title: Row(
        children: <Widget>[
          Expanded(child: Text(label)),
          if (!scanning && onTap != null)
            Icon(Icons.expand_more, size: 18, color: colors.onSurfaceVariant),
        ],
      ),
      trailing: TextButton(
        key: const ValueKey<String>('nfc-tag-action'),
        onPressed: scanning ? onCancel : (canSet ? onSet : null),
        child: Text(scanning ? l10n.cancel : l10n.nfcTagInstall),
      ),
    );
  }
}
