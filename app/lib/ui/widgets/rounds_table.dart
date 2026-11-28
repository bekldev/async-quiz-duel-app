import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../theme.dart';
import 'category_icon.dart';
import 'result_dots.dart';

/// Overview of all rounds: category plus the results of both players. The current round is marked.
class RoundsTable extends StatelessWidget {
  const RoundsTable({super.key, required this.game, this.onRoundTap});

  final Game game;

  /// Called for rounds in which the user already answered questions.
  final void Function(Round round)? onRoundTap;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < game.totalRounds; i++) {
      if (i > 0) rows.add(const Divider(indent: 16, endIndent: 16));
      rows.add(_row(context, i < game.rounds.length ? game.rounds[i] : null, i));
    }
    return Card(clipBehavior: Clip.antiAlias, child: Column(children: rows));
  }

  Widget _row(BuildContext context, Round? round, int index) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final empty = List<bool?>.filled(3, null);
    final tappable = round != null && round.questions.isNotEmpty && onRoundTap != null;
    final current = !game.isFinished && index == game.currentRound;
    final category = round?.category;

    return Material(
      color: current ? p.brass.withValues(alpha: 0.10) : Colors.transparent,
      child: InkWell(
        onTap: tappable ? () => onRoundTap!(round) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              ResultDots(results: round?.myResults ?? empty),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (category != null) ...[
                      Icon(categoryIcon(category.key), size: 18, color: p.brassText),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        category?.name ?? l10n.roundLabel(index + 1),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: category == null ? FontWeight.w400 : FontWeight.w600,
                          color: category == null ? p.inkMuted : p.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ResultDots(results: round?.opponentResults ?? empty),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Du 4 : 2 Anna" header shown above the rounds.
class ScoreHeader extends StatelessWidget {
  const ScoreHeader({super.key, required this.game, this.subtitle});

  final Game game;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    Widget name(String text, TextAlign align) => Expanded(
          child: Text(text,
              textAlign: align,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleMedium!.copyWith(color: p.inkMuted)),
        );
    return Column(
      children: [
        Row(
          children: [
            name(l10n.you, TextAlign.end),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(l10n.score(game.myScore, game.opponentScore), style: context.text.displayMedium),
            ),
            name(game.opponent.nickname, TextAlign.start),
          ],
        ),
        if (subtitle != null)
          Text(subtitle!.toUpperCase(),
              style: TextStyle(color: p.brassText, fontWeight: FontWeight.w700, letterSpacing: 1.4, fontSize: 12)),
      ],
    );
  }
}
