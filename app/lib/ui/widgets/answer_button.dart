import 'package:material_ui/material_ui.dart';

import '../theme.dart';

enum AnswerState { neutral, correct, wrong, dimmed }

/// The state of answer [index] after the correct answer is known.
AnswerState revealedState(int index, {required int correctIndex, required int? choice}) {
  if (index == correctIndex) return AnswerState.correct;
  if (index == choice) return AnswerState.wrong;
  return AnswerState.dimmed;
}

/// Large answer button that turns green or red once the answer is revealed.
class AnswerButton extends StatelessWidget {
  const AnswerButton({super.key, required this.label, required this.state, this.onPressed});

  final String label;
  final AnswerState state;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground, icon) = switch (state) {
      AnswerState.neutral => (colors.secondaryContainer, colors.onSecondaryContainer, null),
      AnswerState.correct => (colors.correct, colors.onCorrect, Icons.check_circle),
      AnswerState.wrong => (colors.wrong, colors.onError, Icons.cancel),
      AnswerState.dimmed => (colors.surfaceContainerHighest, colors.onSurface.withValues(alpha: 0.5), null),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: background,
          disabledForegroundColor: foreground,
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
        ),
        child: Row(
          children: [
            Expanded(child: Text(label, textAlign: TextAlign.center)),
            if (icon != null) Icon(icon),
          ],
        ),
      ),
    );
  }
}
