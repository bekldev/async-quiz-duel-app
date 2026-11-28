import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/settings_storage.dart';
import 'ui/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The saved language is read before the first frame, so the app never starts in the wrong language.
  final settings = SettingsStorage();
  String? language;
  try {
    language = await settings.language();
  } catch (_) {
    // Without stored settings the app follows the device language.
  }
  runApp(
    ProviderScope(
      // Automatic retries are off so errors show up right away with a retry button.
      retry: (_, _) => null,
      overrides: [
        settingsStorageProvider.overrideWithValue(settings),
        savedLanguageProvider.overrideWithValue(language),
      ],
      child: const QuizDuelApp(),
    ),
  );
}
