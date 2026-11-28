import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Three small boxes like on an answer sheet: filled green or red, empty while not played.
class ResultDots extends StatelessWidget {
  const ResultDots({super.key, required this.results, this.size = 14});

  final List<bool?> results;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final result in results)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: size,
            height: size,
            margin: EdgeInsets.symmetric(horizontal: size * 0.18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size * 0.28),
              color: switch (result) {
                true => p.correct,
                false => p.wrong,
                null => Colors.transparent,
              },
              border: result == null ? Border.all(color: p.rule, width: 1.5) : null,
            ),
          ),
      ],
    );
  }
}
