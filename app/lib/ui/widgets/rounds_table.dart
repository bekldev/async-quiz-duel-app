import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import 'result_dots.dart';

/// Overview of all rounds: category plus the results of both players.
class RoundsTable extends StatelessWidget {
  const RoundsTable({super.key, required this.game, this.onRoundTap});

  final Game game;

  /// Called for rounds in which the user already answered questions.
  final void Function(Round round)? onRoundTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              SizedBox(width: 96, child: Text(l10n.you, style: textTheme.labelLarge)),
              const Spacer(),
              SizedBox(
                width: 96,
                child: Text(game.opponent.nickname,
                    style: textTheme.labelLarge, textAlign: TextAlign.end, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
        for (var i = 0; i < game.totalRounds; i++) _row(context, i < game.rounds.length ? game.rounds[i] : null, i),
      ],
    );
  }

  Widget _row(BuildContext context, Round? round, int index) {
    final empty = List<bool?>.filled(3, null);
    final tappable = round != null && round.questions.isNotEmpty && onRoundTap != null;
    return InkWell(
      onTap: tappable ? () => onRoundTap!(round) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            ResultDots(results: round?.myResults ?? empty),
            Expanded(
              child: Text(
                round?.category?.name ?? AppLocalizations.of(context).roundLabel(index + 1),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: round?.category == null ? TextStyle(color: Theme.of(context).disabledColor) : null,
              ),
            ),
            ResultDots(results: round?.opponentResults ?? empty),
          ],
        ),
      ),
    );
  }
}
