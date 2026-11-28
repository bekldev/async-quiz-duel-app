import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../providers.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(sessionProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(l10n.appTitle, style: textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(l10n.aboutText),
          if (user != null) ...[
            const SizedBox(height: 8),
            Text(l10n.aboutLoggedInAs(user.nickname), style: textTheme.bodySmall),
          ],
          const SizedBox(height: 32),
          Text(l10n.aboutCreditsTitle, style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(l10n.aboutCredits),
          const SizedBox(height: 8),
          const SelectableText('https://opentdb.com'),
          SelectableText(l10n.aboutLicenseUrl),
        ],
      ),
    );
  }
}
