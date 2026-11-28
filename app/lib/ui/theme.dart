import 'package:material_ui/material_ui.dart';

const _seed = Color(0xFF3F51B5);

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(seedColor: _seed, brightness: brightness);
  return ThemeData(
    colorScheme: scheme,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), textStyle: const TextStyle(fontSize: 18)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56), textStyle: const TextStyle(fontSize: 18)),
    ),
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
  );
}

/// Colors for right and wrong answers that work in light and dark mode.
extension AnswerColors on ColorScheme {
  Color get correct => brightness == Brightness.light ? const Color(0xFF2E7D32) : const Color(0xFF81C784);
  Color get wrong => error;
  Color get onCorrect => brightness == Brightness.light ? Colors.white : Colors.black;
}
