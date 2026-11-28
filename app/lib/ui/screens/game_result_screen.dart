import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../navigation.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/error_view.dart';
import '../widgets/rounds_table.dart';
import 'game_screen.dart';

/// Final result of a game with a rematch button.
class GameResultScreen extends ConsumerStatefulWidget {
  const GameResultScreen({super.key, required this.game});

  final Game game;

  @override
  ConsumerState<GameResultScreen> createState() => _GameResultScreenState();
}

class _GameResultScreenState extends ConsumerState<GameResultScreen> {
  bool _busy = false;

  Future<void> _rematch() async {
    setState(() => _busy = true);
    try {
      final game = await ref.read(apiClientProvider).rematch(widget.game.id);
      if (mounted) await openGame(context, ref, game.id, replace: true);
    } catch (e) {
      if (mounted) {
        showErrorSnackBar(context, e);
        setState(() => _busy = false);
      }
    }
  }

  String? _reason(AppLocalizations l10n) {
    final game = widget.game;
    final opponent = game.opponent.nickname;
    final iLost = game.result == GameResult.lost;
    return switch (game.endReason) {
      EndReason.resigned => iLost ? l10n.endReasonResignedByYou : l10n.endReasonResignedByOpponent(opponent),
      EndReason.inactive => iLost ? l10n.endReasonInactiveYou : l10n.endReasonInactiveOpponent(opponent),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final game = widget.game;
    final (title, icon, color) = switch (game.result) {
      GameResult.won => (l10n.resultWon, Icons.emoji_events, colors.correct),
      GameResult.lost => (l10n.resultLost, Icons.sentiment_dissatisfied, colors.error),
      _ => (l10n.resultDraw, Icons.handshake, colors.primary),
    };
    final reason = _reason(l10n);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.gameResultTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 24),
        children: [
          Icon(icon, size: 72, color: color),
          Text(title, style: textTheme.headlineMedium?.copyWith(color: color), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(l10n.score(game.myScore, game.opponentScore), style: textTheme.displaySmall, textAlign: TextAlign.center),
          Text(l10n.versus(game.opponent.nickname), textAlign: TextAlign.center),
          if (reason != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(reason, textAlign: TextAlign.center)),
          const SizedBox(height: 16),
          RoundsTable(game: game, onRoundTap: (round) => openRound(context, game, round)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _busy ? null : _rematch,
            icon: const Icon(Icons.replay),
            label: Text(l10n.rematch),
          ),
        ),
      ),
    );
  }
}
