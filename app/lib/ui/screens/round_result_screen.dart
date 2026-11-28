import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/answer_button.dart';
import '../widgets/error_view.dart';
import '../widgets/result_dots.dart';
import 'category_screen.dart';
import 'question_screen.dart';

/// Shows the questions of one round with the correct answers and both players' results.
class RoundResultScreen extends ConsumerWidget {
  const RoundResultScreen({super.key, required this.gameId, required this.roundIndex, this.continuePlay = false});

  final int gameId;
  final int roundIndex;

  /// True right after playing the round: shows a button to go on with the game.
  final bool continuePlay;

  void _continue(BuildContext context, Game game) {
    final next = switch (game.nextAction) {
      NextAction.chooseCategory => CategoryScreen(game: game),
      NextAction.answer => QuestionScreen(gameId: game.id),
      _ => null,
    };
    if (next == null) {
      Navigator.of(context).pop(); // back to the game, which shows the result if it is finished
    } else {
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => next));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final game = ref.watch(gameProvider(gameId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.roundResultTitle(roundIndex + 1))),
      body: game.when(
        data: (game) => _RoundView(game: game, round: game.rounds[roundIndex]),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(error: error, onRetry: () => ref.invalidate(gameProvider(gameId))),
      ),
      bottomNavigationBar: continuePlay && game.hasValue
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(onPressed: () => _continue(context, game.requireValue), child: Text(l10n.next)),
              ),
            )
          : null,
    );
  }
}

class _RoundView extends StatelessWidget {
  const _RoundView({required this.game, required this.round});

  final Game game;
  final Round round;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (round.category != null)
          Text(round.category!.name, style: textTheme.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Column(children: [Text(l10n.you), const SizedBox(height: 4), ResultDots(results: round.myResults)]),
            Column(children: [
              Text(game.opponent.nickname),
              const SizedBox(height: 4),
              ResultDots(results: round.opponentResults),
            ]),
          ],
        ),
        if (!round.opponentPlayed && !game.isFinished)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(l10n.opponentNotPlayedYet(game.opponent.nickname), textAlign: TextAlign.center),
          ),
        const SizedBox(height: 16),
        for (final question in round.questions) _QuestionReview(game: game, round: round, question: question),
      ],
    );
  }
}

class _QuestionReview extends StatelessWidget {
  const _QuestionReview({required this.game, required this.round, required this.question});

  final Game game;
  final Round round;
  final ReviewedQuestion question;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final labels = question.answers ?? [l10n.answerTrue, l10n.answerFalse];
    final opponent = round.opponentResults[question.position];
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(question.text, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (var i = 0; i < labels.length; i++)
              AnswerButton(
                label: labels[i],
                state: revealedState(i, correctIndex: question.correctIndex, choice: question.myChoice),
              ),
            if (opponent != null)
              Row(
                children: [
                  Text(l10n.opponentResult(game.opponent.nickname)),
                  const SizedBox(width: 8),
                  Icon(opponent ? Icons.check_circle : Icons.cancel, color: opponent ? colors.correct : colors.wrong),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
