import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../widgets/error_view.dart';
import 'question_screen.dart';

/// The starting player of a round picks one of three categories.
class CategoryScreen extends ConsumerStatefulWidget {
  const CategoryScreen({super.key, required this.game});

  final Game game;

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  bool _busy = false;

  Future<void> _choose(Category category) async {
    setState(() => _busy = true);
    try {
      await ref.read(apiClientProvider).chooseCategory(widget.game.id, category.key);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => QuestionScreen(gameId: widget.game.id)),
      );
    } catch (e) {
      if (mounted) {
        showErrorSnackBar(context, e);
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = widget.game.categoryOptions ?? const <Category>[];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.roundOf(widget.game.currentRound + 1, widget.game.totalRounds))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.categoryTitle,
                  style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              for (final category in options) ...[
                SizedBox(
                  height: 88,
                  child: FilledButton.tonal(
                    onPressed: _busy ? null : () => _choose(category),
                    child: Text(category.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20)),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (_busy) const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
      ),
    );
  }
}
