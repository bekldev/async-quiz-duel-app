import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Three small circles: green for correct, red for wrong, grey for not played.
class ResultDots extends StatelessWidget {
  const ResultDots({super.key, required this.results});

  final List<bool?> results;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final result in results)
          Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: switch (result) {
                true => colors.correct,
                false => colors.wrong,
                null => colors.outlineVariant,
              },
            ),
          ),
      ],
    );
  }
}
