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
import '../widgets/result_seal.dart';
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
    final p = context.palette;
    final game = widget.game;
    final (title, color) = switch (game.result) {
      GameResult.won => (l10n.resultWon, p.ink),
      GameResult.lost => (l10n.resultLost, p.inkMuted),
      _ => (l10n.resultDraw, p.ink),
    };
    final reason = _reason(l10n);

    return Paper(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(l10n.versus(game.opponent.nickname))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Center(child: ResultSeal(result: game.result, myScore: game.myScore, opponentScore: game.opponentScore)),
            const SizedBox(height: 20),
            FadeIn(
              index: 2,
              child: DotText(title,
                  textAlign: TextAlign.center, style: context.text.displaySmall!.copyWith(color: color)),
            ),
            if (reason != null)
              FadeIn(
                index: 3,
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(reason, textAlign: TextAlign.center, style: TextStyle(color: p.inkMuted)),
                ),
              ),
            const SizedBox(height: 28),
            FadeIn(index: 4, child: RoundsTable(game: game, onRoundTap: (round) => openRound(context, game, round))),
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
      ),
    );
  }
}
