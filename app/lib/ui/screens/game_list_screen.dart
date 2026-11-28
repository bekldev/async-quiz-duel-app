import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../navigation.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/error_view.dart';
import '../widgets/fade_in.dart';
import '../widgets/paper.dart';
import '../widgets/poller.dart';
import 'about_screen.dart';
import 'new_game_screen.dart';

class GameListScreen extends ConsumerWidget {
  const GameListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final games = ref.watch(gameListProvider);

    return Paper(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          titleSpacing: 16,
          title: Row(
            children: [
              const LogoMark(size: 34),
              const SizedBox(width: 12),
              DotText(l10n.appTitle),
            ],
          ),
          actions: [
            IconButton(
              tooltip: l10n.about,
              icon: const Icon(Icons.info_outline),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen())),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: Text(l10n.newGame),
          onPressed: () async {
            await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NewGameScreen()));
            ref.invalidate(gameListProvider);
          },
        ),
        body: Poller(
          onPoll: () => ref.invalidate(gameListProvider),
          child: games.when(
            data: (list) => RefreshIndicator(
              onRefresh: () => ref.refresh(gameListProvider.future),
              child: _GameListView(list: list),
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => ErrorView(error: error, onRetry: () => ref.invalidate(gameListProvider)),
          ),
        ),
      ),
    );
  }
}

class _GameListView extends StatelessWidget {
  const _GameListView({required this.list});

  final GameList list;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (list.isEmpty) return const _EmptyState();

    var index = 0;
    Widget item(Widget child) => FadeIn(index: index++, child: child);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 104),
      children: [
        if (list.yourTurn.isNotEmpty) ...[
          _SectionHeader(l10n.sectionYourTurn),
          for (final game in list.yourTurn) item(_GameCard(game: game)),
        ],
        if (list.theirTurn.isNotEmpty || list.searching) ...[
          _SectionHeader(l10n.sectionTheirTurn),
          if (list.searching) item(const _SearchingCard()),
          for (final game in list.theirTurn) item(_GameCard(game: game)),
        ],
        if (list.finished.isNotEmpty) ...[
          _SectionHeader(l10n.sectionFinished),
          for (final game in list.finished) item(_GameCard(game: game)),
        ],
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(32, 72, 32, 32),
      children: [
        FadeIn(
          child: Text('?',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: serif, fontWeight: FontWeight.w600, fontSize: 120, height: 1, color: p.brass)),
        ),
        const SizedBox(height: 16),
        FadeIn(index: 1, child: DotText(l10n.noGames, textAlign: TextAlign.center, style: context.text.headlineSmall)),
        const SizedBox(height: 8),
        FadeIn(
          index: 2,
          child: Text(l10n.noGamesHint, textAlign: TextAlign.center, style: TextStyle(color: p.inkMuted)),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: context.palette.brassText,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _GameCard extends ConsumerWidget {
  const _GameCard({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final active = !game.isFinished && game.yourTurn;
    final subtitle = switch (game.result) {
      GameResult.won => l10n.resultWon,
      GameResult.lost => l10n.resultLost,
      GameResult.draw => l10n.resultDraw,
      null => l10n.roundOf(game.currentRound + 1, game.totalRounds),
    };
    final subtitleColor = switch (game.result) {
      GameResult.won => p.correct,
      GameResult.lost => p.wrong,
      _ => p.inkMuted,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: active ? p.brass : p.rule, width: active ? 1.5 : 1),
        ),
        child: InkWell(
          onTap: () => openGame(context, ref, game.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                _Initial(name: game.opponent.nickname, highlighted: active),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(game.opponent.nickname, style: context.text.titleMedium, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(subtitle, style: TextStyle(color: subtitleColor, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                Text(l10n.score(game.myScore, game.opponentScore),
                    style: context.text.headlineSmall!.copyWith(fontSize: 24)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Initial extends StatelessWidget {
  const _Initial({required this.name, required this.highlighted});

  final String name;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: highlighted ? p.brass : Colors.transparent,
        border: highlighted ? null : Border.all(color: p.rule, width: 1.5),
      ),
      child: Text(
        name.characters.first.toUpperCase(),
        style: TextStyle(
          fontFamily: serif,
          fontWeight: FontWeight.w600,
          fontSize: 20,
          height: 1,
          color: highlighted ? QuizPalette.light.ink : p.ink,
        ),
      ),
    );
  }
}

class _SearchingCard extends ConsumerWidget {
  const _SearchingCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: Row(
            children: [
              const SizedBox.square(dimension: 44, child: Padding(
                padding: EdgeInsets.all(10),
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )),
              const SizedBox(width: 14),
              Expanded(child: Text(l10n.searchingOpponent, style: context.text.titleMedium)),
              TextButton(
                onPressed: () async {
                  try {
                    await ref.read(apiClientProvider).stopSearching();
                  } catch (e) {
                    if (context.mounted) showErrorSnackBar(context, e);
                  }
                  ref.invalidate(gameListProvider);
                },
                child: Text(l10n.stopSearching),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
