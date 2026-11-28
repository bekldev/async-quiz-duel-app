import 'package:material_ui/material_ui.dart';

/// Visual identity: ink on paper, with brass as the single accent.
/// Serif (Fraunces) for headlines, scores and questions, sans (Source Sans 3) for the interface.
const serif = 'Fraunces';
const sans = 'SourceSans3';

/// Brand colors that Material's ColorScheme has no slot for.
@immutable
class QuizPalette extends ThemeExtension<QuizPalette> {
  const QuizPalette({
    required this.paper,
    required this.card,
    required this.ink,
    required this.inkMuted,
    required this.rule,
    required this.brass,
    required this.brassText,
    required this.correct,
    required this.onCorrect,
    required this.wrong,
    required this.onWrong,
  });

  final Color paper;
  final Color card;
  final Color ink;
  final Color inkMuted;

  /// Hairlines, borders and empty result boxes.
  final Color rule;

  /// Accent for shapes and large type.
  final Color brass;

  /// Accent for small text, darker in light mode so it stays readable.
  final Color brassText;
  final Color correct;
  final Color onCorrect;
  final Color wrong;
  final Color onWrong;

  static const light = QuizPalette(
    paper: Color(0xFFF6F1E7),
    card: Color(0xFFFFFCF6),
    ink: Color(0xFF1B2340),
    inkMuted: Color(0xFF5D6378),
    rule: Color(0xFFE0D7C6),
    brass: Color(0xFFC8902E),
    brassText: Color(0xFF8A5D14),
    correct: Color(0xFF2F7D5B),
    onCorrect: Color(0xFFFFFCF6),
    wrong: Color(0xFFB8433A),
    onWrong: Color(0xFFFFFCF6),
  );

  static const dark = QuizPalette(
    paper: Color(0xFF11152A),
    card: Color(0xFF1A1F38),
    ink: Color(0xFFEEE8DA),
    inkMuted: Color(0xFFA5A9BA),
    rule: Color(0xFF2E3454),
    brass: Color(0xFFE3B25C),
    brassText: Color(0xFFE3B25C),
    correct: Color(0xFF6CC59A),
    onCorrect: Color(0xFF0D2619),
    wrong: Color(0xFFEE8577),
    onWrong: Color(0xFF3A0F0A),
  );

  @override
  QuizPalette copyWith() => this;

  @override
  QuizPalette lerp(QuizPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return QuizPalette(
      paper: mix(paper, other.paper),
      card: mix(card, other.card),
      ink: mix(ink, other.ink),
      inkMuted: mix(inkMuted, other.inkMuted),
      rule: mix(rule, other.rule),
      brass: mix(brass, other.brass),
      brassText: mix(brassText, other.brassText),
      correct: mix(correct, other.correct),
      onCorrect: mix(onCorrect, other.onCorrect),
      wrong: mix(wrong, other.wrong),
      onWrong: mix(onWrong, other.onWrong),
    );
  }
}

extension QuizTheme on BuildContext {
  QuizPalette get palette => Theme.of(this).extension<QuizPalette>() ?? QuizPalette.light;
  TextTheme get text => Theme.of(this).textTheme;
}

ThemeData buildTheme(Brightness brightness) {
  final p = brightness == Brightness.light ? QuizPalette.light : QuizPalette.dark;
  final scheme = ColorScheme.fromSeed(seedColor: p.ink, brightness: brightness).copyWith(
    primary: p.ink,
    onPrimary: p.paper,
    secondary: p.brass,
    onSecondary: QuizPalette.light.ink,
    surface: p.paper,
    onSurface: p.ink,
    onSurfaceVariant: p.inkMuted,
    surfaceContainerLowest: p.card,
    surfaceContainerLow: p.card,
    surfaceContainer: p.card,
    surfaceContainerHigh: p.card,
    surfaceContainerHighest: p.rule,
    outline: p.inkMuted,
    outlineVariant: p.rule,
    error: p.wrong,
    onError: p.onWrong,
    surfaceTint: Colors.transparent,
  );

  final base = Typography.material2021(platform: TargetPlatform.android)
      .englishLike
      .merge(brightness == Brightness.light ? Typography.blackMountainView : Typography.whiteMountainView)
      .apply(fontFamily: sans, bodyColor: p.ink, displayColor: p.ink);
  TextStyle display(TextStyle? s) => s!.copyWith(fontFamily: serif, fontWeight: FontWeight.w600, letterSpacing: 0);
  final textTheme = base.copyWith(
    displayLarge: display(base.displayLarge),
    displayMedium: display(base.displayMedium),
    displaySmall: display(base.displaySmall),
    headlineLarge: display(base.headlineLarge),
    headlineMedium: display(base.headlineMedium),
    headlineSmall: display(base.headlineSmall),
    titleLarge: display(base.titleLarge),
    titleMedium: base.titleMedium!.copyWith(fontWeight: FontWeight.w600),
    labelLarge: base.labelLarge!.copyWith(fontWeight: FontWeight.w600, fontSize: 16),
    bodyLarge: base.bodyLarge!.copyWith(fontSize: 17, height: 1.4),
    bodyMedium: base.bodyMedium!.copyWith(fontSize: 15, height: 1.4),
  );

  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    textTheme: textTheme,
    fontFamily: sans,
    scaffoldBackgroundColor: p.paper,
    extensions: [p],
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: p.paper,
      foregroundColor: p.ink,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge!.copyWith(fontSize: 22),
    ),
    cardTheme: CardThemeData(
      color: p.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: rounded.copyWith(side: BorderSide(color: p.rule)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: p.ink,
        foregroundColor: p.paper,
        shape: rounded,
        textStyle: const TextStyle(fontFamily: sans, fontSize: 18, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        foregroundColor: p.ink,
        side: BorderSide(color: p.ink, width: 1.5),
        shape: rounded,
        textStyle: const TextStyle(fontFamily: sans, fontSize: 18, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.brassText,
        textStyle: const TextStyle(fontFamily: sans, fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: p.brass,
      foregroundColor: QuizPalette.light.ink,
      elevation: 2,
      highlightElevation: 4,
      shape: rounded,
      extendedTextStyle: const TextStyle(fontFamily: sans, fontSize: 17, fontWeight: FontWeight.w600),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.rule)),
      enabledBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.rule)),
      focusedBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.ink, width: 2)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.brass),
    dividerTheme: DividerThemeData(color: p.rule, space: 1, thickness: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.ink,
      contentTextStyle: TextStyle(fontFamily: sans, color: p.paper, fontSize: 15),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.card,
      shape: rounded,
      titleTextStyle: textTheme.headlineSmall,
    ),
    popupMenuTheme: PopupMenuThemeData(color: p.card, shape: rounded),
  );
}
