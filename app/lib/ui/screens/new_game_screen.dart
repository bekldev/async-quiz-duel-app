import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../navigation.dart';
import '../providers.dart';
import '../widgets/error_view.dart';

/// Start a game against a random opponent or a player with a known nickname.
class NewGameScreen extends ConsumerStatefulWidget {
  const NewGameScreen({super.key});

  @override
  ConsumerState<NewGameScreen> createState() => _NewGameScreenState();
}

class _NewGameScreenState extends ConsumerState<NewGameScreen> {
  final _nickname = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _random() async {
    await _run(() async {
      final result = await ref.read(apiClientProvider).findRandomOpponent();
      if (!mounted) return;
      if (result.queued) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).queued)));
        Navigator.of(context).pop();
      } else {
        await openGame(context, ref, result.game!.id, replace: true);
      }
    });
  }

  Future<void> _challenge() async {
    final nickname = _nickname.text.trim();
    if (nickname.isEmpty) return;
    await _run(() async {
      final game = await ref.read(apiClientProvider).challenge(nickname);
      if (mounted) await openGame(context, ref, game.id, replace: true);
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.newGameTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(l10n.randomOpponent, style: textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(l10n.randomOpponentInfo),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _random,
            icon: const Icon(Icons.shuffle),
            label: Text(l10n.randomOpponent),
          ),
          const SizedBox(height: 40),
          Text(l10n.challengeByNickname, style: textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _nickname,
            textInputAction: TextInputAction.go,
            decoration: InputDecoration(labelText: l10n.opponentNicknameLabel),
            onSubmitted: (_) => _challenge(),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _busy ? null : _challenge,
            icon: const Icon(Icons.person_search),
            label: Text(l10n.challenge),
          ),
        ],
      ),
    );
  }
}
