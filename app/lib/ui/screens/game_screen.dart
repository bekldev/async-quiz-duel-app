import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/error_view.dart';
import '../widgets/paper.dart';
import '../widgets/poller.dart';
import '../widgets/rounds_table.dart';
import 'category_screen.dart';
import 'game_result_screen.dart';
import 'question_screen.dart';
import 'round_result_screen.dart';

/// One game: the round overview while it runs, the result once it is finished.
class GameScreen extends ConsumerWidget {
  const GameScreen({super.key, required this.gameId});

  final int gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(gameProvider(gameId));
    return game.when(
      data: (data) =>
          data.isFinished ? GameResultScreen(game: data) : _ActiveGame(game: data, refreshing: game.isLoading),
      loading: () => Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(error: error, onRetry: () => ref.invalidate(gameProvider(gameId))),
      ),
    );
  }
}

/// Starts the user's part of the current round: category choice or questions.
Future<void> playTurn(BuildContext context, WidgetRef ref, Game game) async {
  final screen = switch (game.nextAction) {
    NextAction.chooseCategory => CategoryScreen(game: game),
    NextAction.answer => QuestionScreen(gameId: game.id),
    _ => null,
  };
  if (screen == null) return;
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  ref.invalidate(gameProvider(game.id));
}

void openRound(BuildContext context, Game game, Round round) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => RoundResultScreen(gameId: game.id, roundIndex: round.index)),
  );
}

class _ActiveGame extends ConsumerWidget {
  const _ActiveGame({required this.game, required this.refreshing});

  final Game game;

  /// True while a newer state is loading. The action buttons wait for it,
  /// so they never offer a move based on the state from before the last move.
  final bool refreshing;

  Future<void> _resign(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.resignConfirmTitle),
        content: Text(l10n.resignConfirmText),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.resign)),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(apiClientProvider).resign(game.id);
    } catch (e) {
      if (context.mounted) showErrorSnackBar(context, e);
    }
    ref.invalidate(gameProvider(game.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;

    return Paper(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(l10n.versus(game.opponent.nickname)),
          actions: [
            PopupMenuButton<void>(
              itemBuilder: (context) => [
                PopupMenuItem(onTap: () => _resign(context, ref), child: Text(l10n.resign)),
              ],
            ),
          ],
        ),
        body: Poller(
          onPoll: () {
            if (!game.yourTurn) ref.invalidate(gameProvider(game.id));
          },
          child: RefreshIndicator(
            onRefresh: () => ref.refresh(gameProvider(game.id).future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                ScoreHeader(
                  game: game,
                  subtitle: [
                    l10n.roundOf(game.currentRound + 1, game.totalRounds),
                    if (game.difficulty != Difficulty.mixed) l10n.difficultyName(game.difficulty.name),
                  ].join(' · '),
                ),
                const SizedBox(height: 24),
                RoundsTable(game: game, onRoundTap: (round) => openRound(context, game, round)),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: switch (game.nextAction) {
              _ when refreshing => const SizedBox(height: 56, child: Center(child: CircularProgressIndicator())),
              NextAction.chooseCategory => FilledButton(
                  onPressed: () => playTurn(context, ref, game),
                  child: Text(l10n.chooseCategory),
                ),
              NextAction.answer => FilledButton(
                  onPressed: () => playTurn(context, ref, game),
                  child: Text(l10n.play),
                ),
              _ => SizedBox(
                  height: 56,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.hourglass_top, color: p.brassText, size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(l10n.waitingForOpponent(game.opponent.nickname),
                            style: context.text.titleMedium!.copyWith(color: p.inkMuted)),
                      ),
                    ],
                  ),
                ),
            },
          ),
        ),
      ),
    );
  }
}
