import 'dart:async';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../core/app_languages.dart';
import '../../core/base_screen.dart';
import '../../l10n/app_localizations.dart';

/// История изменений, встроенная в приложение.
///
/// Тексты лежат в CHANGELOG.md для русского и CHANGELOG.<код>.md для остальных
/// языков; при выпуске их обновляет tool/release.ps1. У новых языков в файле
/// только последняя версия и новые записи.
class WhatsNewPage extends StatefulWidget {
  const WhatsNewPage({super.key});

  @override
  State<WhatsNewPage> createState() => _WhatsNewPageState();
}

class _WhatsNewPageState extends State<WhatsNewPage> {
  String? _languageCode;
  Future<String>? _notes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final String languageCode = Localizations.localeOf(context).languageCode;
    if (languageCode != _languageCode) {
      _languageCode = languageCode;
      _notes = rootBundle.loadString(_releaseNotesAsset(languageCode));
    }
  }

  /// Файл истории изменений для языка; неизвестный язык получает английский.
  static String _releaseNotesAsset(String languageCode) {
    if (languageCode == 'ru') {
      return 'CHANGELOG.md';
    }
    if (languageCode == 'en' || !isSupportedAppLanguageCode(languageCode)) {
      return 'CHANGELOG.en.md';
    }
    return 'CHANGELOG.$languageCode.md';
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return BaseScreen(
      nfcActive: false,
      title: Text(l10n.whatsNewTitle),
      body: FutureBuilder<String>(
        future: _notes,
        builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(l10n.whatsNewLoadError));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return _ReleaseNotes(source: snapshot.data!);
        },
      ),
    );
  }
}

class _ReleaseNotes extends StatelessWidget {
  const _ReleaseNotes({required this.source});

  final String source;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _buildNotes(context),
      ),
    );
  }

  List<Widget> _buildNotes(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<Widget> children = <Widget>[];
    final RegExp versionPattern = RegExp(r'^## \[([^\]]+)\]\s+-\s+(.+)$');
    String? currentBullet;
    bool inHistory = false;
    bool skipSection = true;

    void flushBullet() {
      final String? text = currentBullet;
      if (text != null && text.trim().isNotEmpty) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: 16,
                  child: Text('•', style: theme.textTheme.bodyMedium),
                ),
                Expanded(
                  child: Text(text.trim(), style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
          ),
        );
      }
      currentBullet = null;
    }

    for (final String raw in source.split(RegExp(r'\r?\n'))) {
      final String line = raw.trimRight();
      final RegExpMatch? version = versionPattern.firstMatch(line);

      if (line.startsWith('## [')) {
        flushBullet();
        inHistory = true;
        skipSection = true;
        if (version != null && version.group(1) != 'Unreleased') {
          skipSection = false;
          children.add(
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Text(
                '${version.group(1)} — ${version.group(2)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        }
        continue;
      }
      if (!inHistory) {
        continue;
      }
      if (line.startsWith('### ')) {
        flushBullet();
        if (!skipSection) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 6),
              child: Text(
                line.substring(4).trim(),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          );
        }
        continue;
      }
      if (line.startsWith('- ') || line.startsWith('* ')) {
        flushBullet();
        if (!skipSection) {
          currentBullet = line.substring(2).trim();
        }
        continue;
      }
      if (line.trim().isEmpty) {
        flushBullet();
        continue;
      }
      if (skipSection) {
        continue;
      }
      if (currentBullet != null &&
          (raw.startsWith('  ') || raw.startsWith('\t'))) {
        currentBullet = '$currentBullet ${line.trim()}';
        continue;
      }
      flushBullet();
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(line.trim(), style: theme.textTheme.bodyMedium),
        ),
      );
    }
    flushBullet();

    return children;
  }
}
