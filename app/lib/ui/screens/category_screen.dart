import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/category_icon.dart';
import '../widgets/error_view.dart';
import '../widgets/fade_in.dart';
import '../widgets/paper.dart';
import 'question_screen.dart';

/// The starting player of a round picks one of three categories.
class CategoryScreen extends ConsumerStatefulWidget {
  const CategoryScreen({super.key, required this.game});

  final Game game;

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  String? _chosen;

  Future<void> _choose(Category category) async {
    setState(() => _chosen = category.key);
    try {
      await ref.read(apiClientProvider).chooseCategory(widget.game.id, category.key);
      refreshGame(ref, widget.game.id);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => QuestionScreen(gameId: widget.game.id)),
      );
    } catch (e) {
      if (mounted) {
        showErrorSnackBar(context, e);
        setState(() => _chosen = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final options = widget.game.categoryOptions ?? const <Category>[];
    return Paper(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(l10n.roundOf(widget.game.currentRound + 1, widget.game.totalRounds))),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(l10n.categoryTitle, style: context.text.headlineMedium),
              const SizedBox(height: 6),
              Text(l10n.categoryHint(widget.game.opponent.nickname), style: TextStyle(color: p.inkMuted)),
              const SizedBox(height: 24),
              for (final (i, category) in options.indexed)
                FadeIn(
                  index: i + 1,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _CategoryCard(
                      category: category,
                      busy: _chosen == category.key,
                      onTap: _chosen == null ? () => _choose(category) : null,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.busy, required this.onTap});

  final Category category;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: busy ? p.brass : p.rule, width: busy ? 2 : 1),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          child: Row(
            children: [
              CategoryBadge(categoryKey: category.key, size: 52),
              const SizedBox(width: 18),
              Expanded(child: Text(category.name, style: context.text.titleLarge)),
              busy
                  ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : Icon(Icons.arrow_forward, color: p.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}
