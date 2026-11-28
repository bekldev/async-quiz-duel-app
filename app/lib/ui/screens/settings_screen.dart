import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/paper.dart';

/// Language names in their own language, as is common in language pickers.
const _languageNames = {'de': 'Deutsch', 'en': 'English'};

/// Settings (language) and information about the app, including the question credits.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final user = ref.watch(sessionProvider).value;
    final language = ref.watch(languageProvider);

    Widget option(String? code, String label) => ListTile(
          minTileHeight: 56,
          title: Text(label, style: context.text.titleMedium),
          trailing: language == code ? Icon(Icons.check, color: p.correct) : null,
          selected: language == code,
          onTap: () => ref.read(languageProvider.notifier).select(code),
        );

    return Paper(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(l10n.settingsTitle)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(l10n.languageTitle, style: context.text.titleLarge),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  option(null, l10n.languageSystem),
                  for (final locale in AppLocalizations.supportedLocales) ...[
                    const Divider(indent: 16, endIndent: 16),
                    option(locale.languageCode, _languageNames[locale.languageCode] ?? locale.languageCode),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                const LogoMark(size: 56),
                const SizedBox(width: 16),
                Flexible(child: Wordmark(title: l10n.appTitle, fontSize: 30)),
              ],
            ),
            const SizedBox(height: 20),
            Text(l10n.aboutText, style: context.text.bodyLarge),
            if (user != null) ...[
              const SizedBox(height: 8),
              Text(l10n.aboutLoggedInAs(user.nickname), style: TextStyle(color: p.inkMuted)),
            ],
            const SizedBox(height: 28),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.aboutCreditsTitle, style: context.text.titleLarge),
                    const SizedBox(height: 8),
                    Text(l10n.aboutCredits),
                    const SizedBox(height: 12),
                    SelectableText('https://opentdb.com', style: TextStyle(color: p.brassText)),
                    SelectableText(l10n.aboutLicenseUrl, style: TextStyle(color: p.brassText)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
