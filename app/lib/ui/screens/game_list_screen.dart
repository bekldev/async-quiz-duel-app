import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../navigation.dart';
import '../providers.dart';
import '../widgets/error_view.dart';
import '../widgets/poller.dart';
import 'about_screen.dart';
import 'new_game_screen.dart';

class GameListScreen extends ConsumerWidget {
  const GameListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final games = ref.watch(gameListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.gamesTitle),
        actions: [
          IconButton(
            tooltip: l10n.about,
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen())),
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
    );
  }
}

class _GameListView extends ConsumerWidget {
  const _GameListView({required this.list});

  final GameList list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (list.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.all(48),
            child: Text(l10n.noGames, textAlign: TextAlign.center),
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        if (list.yourTurn.isNotEmpty) ...[
          _SectionHeader(l10n.sectionYourTurn),
          for (final game in list.yourTurn) _GameTile(game: game),
        ],
        if (list.theirTurn.isNotEmpty || list.searching) ...[
          _SectionHeader(l10n.sectionTheirTurn),
          if (list.searching) const _SearchingTile(),
          for (final game in list.theirTurn) _GameTile(game: game),
        ],
        if (list.finished.isNotEmpty) ...[
          _SectionHeader(l10n.sectionFinished),
          for (final game in list.finished) _GameTile(game: game),
        ],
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
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
    );
  }
}

class _GameTile extends ConsumerWidget {
  const _GameTile({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final subtitle = switch (game.result) {
      GameResult.won => l10n.resultWon,
      GameResult.lost => l10n.resultLost,
      GameResult.draw => l10n.resultDraw,
      null => l10n.roundOf(game.currentRound + 1, game.totalRounds),
    };
    return ListTile(
      minTileHeight: 72,
      leading: CircleAvatar(child: Text(game.opponent.nickname.characters.first.toUpperCase())),
      title: Text(game.opponent.nickname),
      subtitle: Text(subtitle),
      trailing: Text(
        l10n.score(game.myScore, game.opponentScore),
        style: Theme.of(context).textTheme.titleLarge,
      ),
      onTap: () => openGame(context, ref, game.id),
    );
  }
}

class _SearchingTile extends ConsumerWidget {
  const _SearchingTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      minTileHeight: 72,
      leading: const CircleAvatar(child: Icon(Icons.hourglass_empty)),
      title: Text(l10n.searchingOpponent),
      trailing: TextButton(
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
    );
  }
}
