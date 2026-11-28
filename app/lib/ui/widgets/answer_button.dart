import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../theme.dart';

enum AnswerState { neutral, correct, wrong, dimmed }

/// The state of answer [index] after the correct answer is known.
AnswerState revealedState(int index, {required int correctIndex, required int? choice}) {
  if (index == correctIndex) return AnswerState.correct;
  if (index == choice) return AnswerState.wrong;
  return AnswerState.dimmed;
}

/// Letter shown in front of an answer, like on an exam sheet.
String answerLetter(int index) => String.fromCharCode(0x41 + index);

/// Large answer button. When the answer is revealed the right one lifts briefly, a wrong pick shakes.
class AnswerButton extends StatefulWidget {
  const AnswerButton({
    super.key,
    required this.label,
    required this.letter,
    required this.state,
    this.onPressed,
    this.compact = false,
    this.opponentMark,
    this.opponentMarkLabel,
  });

  final String label;
  final String letter;
  final AnswerState state;
  final VoidCallback? onPressed;

  /// Smaller variant for the round review.
  final bool compact;

  /// Initial of the opponent, shown when this is the answer the opponent chose.
  final String? opponentMark;

  /// Spoken by screen readers for [opponentMark], e.g. "Anna's answer".
  final String? opponentMarkLabel;

  @override
  State<AnswerButton> createState() => _AnswerButtonState();
}

class _AnswerButtonState extends State<AnswerButton> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void didUpdateWidget(AnswerButton old) {
    super.didUpdateWidget(old);
    if (old.state == AnswerState.neutral &&
        (widget.state == AnswerState.correct || widget.state == AnswerState.wrong)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (background, foreground, border) = switch (widget.state) {
      AnswerState.neutral => (p.card, p.ink, p.rule),
      AnswerState.correct => (p.correct, p.onCorrect, p.correct),
      AnswerState.wrong => (p.wrong, p.onWrong, p.wrong),
      AnswerState.dimmed => (p.card, p.inkMuted, p.rule),
    };
    final radius = BorderRadius.circular(16);

    final button = AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      // An answer the opponent chose stays readable, so their marker is easy to spot.
      opacity: widget.state == AnswerState.dimmed && widget.opponentMark == null ? 0.5 : 1,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: background,
          borderRadius: radius,
          border: Border.all(color: border, width: 1.5),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: widget.onPressed,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: widget.compact ? 48 : 64),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: widget.compact ? 8 : 12),
                child: Row(
                  children: [
                    _Badge(letter: widget.letter, state: widget.state, color: foreground, compact: widget.compact),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        widget.label,
                        style: TextStyle(
                          fontFamily: sans,
                          fontSize: widget.compact ? 15 : 17,
                          fontWeight: FontWeight.w600,
                          color: foreground,
                          height: 1.25,
                        ),
                      ),
                    ),
                    if (widget.opponentMark != null)
                      _OpponentMark(
                        initial: widget.opponentMark!,
                        label: widget.opponentMarkLabel,
                        compact: widget.compact,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.symmetric(vertical: widget.compact ? 4 : 6),
      // Announced as a button by screen readers, including whether it was right or wrong.
      child: Semantics(
        button: true,
        enabled: widget.onPressed != null,
        selected: widget.state == AnswerState.correct || widget.state == AnswerState.wrong,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            if (widget.state == AnswerState.wrong) {
              final dx = math.sin(t * math.pi * 5) * 7 * (1 - t);
              return Transform.translate(offset: Offset(dx, 0), child: child);
            }
            final scale = 1 + 0.035 * math.sin(t * math.pi);
            return Transform.scale(scale: scale, child: child);
          },
          child: button,
        ),
      ),
    );
  }
}

/// Small brass circle with the opponent's initial.
class _OpponentMark extends StatelessWidget {
  const _OpponentMark({required this.initial, required this.label, required this.compact});

  final String initial;
  final String? label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 24.0 : 28.0;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        margin: const EdgeInsets.only(left: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: context.palette.brass,
          border: Border.all(color: context.palette.card, width: 2),
        ),
        child: Text(
          initial,
          style: TextStyle(
            fontFamily: serif,
            fontWeight: FontWeight.w600,
            fontSize: size * 0.5,
            height: 1,
            color: QuizPalette.light.ink,
          ),
        ),
      ),
    );
  }
}

/// Initial used for the opponent marker.
String initialOf(String nickname) => nickname.characters.first.toUpperCase();

/// Short sentence on how the opponent did, or null if they have not answered yet.
String? opponentOutcome(AppLocalizations l10n, String nickname, OpponentAnswer? answer) {
  if (answer == null) return null;
  if (answer.choice == null) return l10n.opponentTimedOut(nickname);
  return answer.correct ? l10n.opponentWasRight(nickname) : l10n.opponentWasWrong(nickname);
}

class _Badge extends StatelessWidget {
  const _Badge({required this.letter, required this.state, required this.color, required this.compact});

  final String letter;
  final AnswerState state;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 26.0 : 32.0;
    final icon = switch (state) {
      AnswerState.correct => Icons.check,
      AnswerState.wrong => Icons.close,
      _ => null,
    };
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1.5),
      ),
      child: icon != null
          ? Icon(icon, size: size * 0.6, color: color)
          : Text(
              letter,
              style: TextStyle(
                fontFamily: serif,
                fontWeight: FontWeight.w600,
                fontSize: size * 0.5,
                height: 1,
                color: color,
              ),
            ),
    );
  }
}
