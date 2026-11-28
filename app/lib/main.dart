import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  // Automatic retries are off so errors show up right away with a retry button.
  runApp(ProviderScope(retry: (_, _) => null, child: const QuizDuelApp()));
}
