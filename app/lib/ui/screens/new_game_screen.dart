import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../navigation.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/error_view.dart';
import '../widgets/paper.dart';

/// Start a game against a random opponent or a player with a known nickname.
/// The chosen difficulty applies to both ways.
class NewGameScreen extends ConsumerStatefulWidget {
  const NewGameScreen({super.key});

  @override
  ConsumerState<NewGameScreen> createState() => _NewGameScreenState();
}

class _NewGameScreenState extends ConsumerState<NewGameScreen> {
  final _nickname = TextEditingController();
  Difficulty _difficulty = Difficulty.mixed;
  bool _busy = false;

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _random() async {
    await _run(() async {
      final result = await ref.read(apiClientProvider).findRandomOpponent(_difficulty);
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
      final game = await ref.read(apiClientProvider).challenge(nickname, _difficulty);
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
    final p = context.palette;
    return Paper(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(l10n.newGameTitle)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<Difficulty>(
              initialValue: _difficulty,
              decoration: InputDecoration(labelText: l10n.difficultyLabel, prefixIcon: const Icon(Icons.tune)),
              items: [
                for (final level in Difficulty.values)
                  DropdownMenuItem(value: level, child: Text(l10n.difficultyName(level.name))),
              ],
              onChanged: _busy ? null : (level) => setState(() => _difficulty = level ?? Difficulty.mixed),
            ),
            const SizedBox(height: 16),
            _Option(
              icon: Icons.shuffle,
              title: l10n.randomOpponent,
              text: l10n.randomOpponentInfo,
              child: FilledButton(onPressed: _busy ? null : _random, child: Text(l10n.randomOpponent)),
            ),
            const SizedBox(height: 16),
            _Option(
              icon: Icons.alternate_email,
              title: l10n.challengeByNickname,
              child: Column(
                children: [
                  TextField(
                    controller: _nickname,
                    textInputAction: TextInputAction.go,
                    style: const TextStyle(fontSize: 18),
                    decoration: InputDecoration(labelText: l10n.opponentNicknameLabel),
                    onSubmitted: (_) => _challenge(),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: _busy ? null : _challenge, child: Text(l10n.challenge)),
                ],
              ),
            ),
            if (_busy) Padding(padding: const EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: p.brass))),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({required this.icon, required this.title, this.text, required this.child});

  final IconData icon;
  final String title;
  final String? text;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: p.brassText),
                const SizedBox(width: 10),
                Text(title, style: context.text.titleLarge),
              ],
            ),
            if (text != null) ...[
              const SizedBox(height: 6),
              Text(text!, style: TextStyle(color: p.inkMuted)),
            ],
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
