import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'ui/navigation.dart';
import 'ui/providers.dart';
import 'ui/screens/game_list_screen.dart';
import 'ui/screens/nickname_screen.dart';
import 'ui/theme.dart';
import 'ui/widgets/error_view.dart';

/// App strings plus the Material/Cupertino strings of material_ui. Used by the app and the tests.
const localizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

class QuizDuelApp extends ConsumerWidget {
  const QuizDuelApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider);
    return MaterialApp(
      // null follows the device language.
      locale: language == null ? null : Locale(language),
      navigatorKey: navigatorKey,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      localizationsDelegates: localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const _Start(),
    );
  }
}

/// Shows the nickname setup on first launch, the game list afterwards.
class _Start extends ConsumerWidget {
  const _Start();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    ref.watch(pushRegistrationProvider); // registers for push notifications after sign-in
    return session.when(
      data: (user) => user == null ? const NicknameScreen() : const GameListScreen(),
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        body: ErrorView(error: error, onRetry: () => ref.invalidate(sessionProvider)),
      ),
    );
  }
}
