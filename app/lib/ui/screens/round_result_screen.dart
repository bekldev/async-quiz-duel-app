import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/answer_button.dart';
import '../widgets/category_icon.dart';
import '../widgets/error_view.dart';
import '../widgets/fade_in.dart';
import '../widgets/paper.dart';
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
    return Paper(
      child: Scaffold(
        backgroundColor: Colors.transparent,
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
                  child: FilledButton(
                      onPressed: () => _continue(context, game.requireValue), child: Text(l10n.next)),
                ),
              )
            : null,
      ),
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
    final p = context.palette;
    Widget player(String name, List<bool?> results) => Column(
          children: [
            Text(name, style: context.text.titleMedium!.copyWith(color: p.inkMuted), overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            ResultDots(results: results, size: 22),
          ],
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (round.category != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CategoryBadge(categoryKey: round.category!.key, size: 36),
              const SizedBox(width: 10),
              Flexible(child: Text(round.category!.name, style: context.text.headlineSmall)),
            ],
          ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: player(l10n.you, round.myResults)),
            Text(':', style: context.text.headlineMedium!.copyWith(color: p.rule)),
            Expanded(child: player(game.opponent.nickname, round.opponentResults)),
          ],
        ),
        if (!round.opponentPlayed && !game.isFinished)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(l10n.opponentNotPlayedYet(game.opponent.nickname),
                textAlign: TextAlign.center, style: TextStyle(color: p.inkMuted)),
          ),
        const SizedBox(height: 20),
        for (final (i, question) in round.questions.indexed)
          FadeIn(index: i, child: _QuestionReview(game: game, round: round, question: question)),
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
    final p = context.palette;
    final labels = question.answers ?? [l10n.answerTrue, l10n.answerFalse];
    final opponent = round.opponentResults[question.position];
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                question.text,
                style: TextStyle(fontFamily: serif, fontWeight: FontWeight.w500, fontSize: 18, height: 1.35, color: p.ink),
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < labels.length; i++)
                AnswerButton(
                  compact: true,
                  label: labels[i],
                  letter: answerLetter(i),
                  state: revealedState(i, correctIndex: question.correctIndex, choice: question.myChoice),
                ),
              if (opponent != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Text(l10n.opponentResult(game.opponent.nickname), style: TextStyle(color: p.inkMuted)),
                      const SizedBox(width: 8),
                      ResultDots(results: [opponent], size: 16),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
