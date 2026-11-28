import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/paper.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final user = ref.watch(sessionProvider).value;
    return Paper(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(l10n.aboutTitle)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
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
