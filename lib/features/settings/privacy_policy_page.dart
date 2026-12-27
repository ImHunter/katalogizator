import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../core/base_screen.dart';
import '../../l10n/app_localizations.dart';

/// Политика конфиденциальности, встроенная в приложение.
///
/// Текст лежит в assets и не требует интернета. Русская версия обязательна
/// для RuStore; английская показывается для всех языков, кроме русского.
class PrivacyPolicyPage extends StatefulWidget {
  const PrivacyPolicyPage({super.key});

  @override
  State<PrivacyPolicyPage> createState() => _PrivacyPolicyPageState();
}

class _PrivacyPolicyPageState extends State<PrivacyPolicyPage> {
  String? _languageCode;
  Future<String>? _policy;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final String languageCode =
        Localizations.localeOf(context).languageCode == 'ru' ? 'ru' : 'en';
    if (languageCode != _languageCode) {
      _languageCode = languageCode;
      _policy = rootBundle.loadString('assets/legal/privacy_$languageCode.txt');
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return BaseScreen(
      nfcActive: false,
      title: Text(l10n.privacyPolicyTitle),
      body: FutureBuilder<String>(
        future: _policy,
        builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(l10n.privacyPolicyLoadError));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SelectableText(snapshot.data!),
          );
        },
      ),
    );
  }
}
