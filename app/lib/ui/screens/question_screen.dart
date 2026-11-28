import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/api_client.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/answer_button.dart';
import '../widgets/category_icon.dart';
import '../widgets/countdown_ring.dart';
import '../widgets/error_view.dart';
import '../widgets/paper.dart';
import '../widgets/result_dots.dart';
import 'round_result_screen.dart';

enum _Phase { loading, asking, submitting, feedback, error }

/// Plays the user's questions of the current round one after another.
/// The server starts the timer when it sends a question and grades the answer.
class QuestionScreen extends ConsumerStatefulWidget {
  const QuestionScreen({super.key, required this.gameId});

  final int gameId;

  @override
  ConsumerState<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends ConsumerState<QuestionScreen> {
  _Phase _phase = _Phase.loading;
  Question? _question;
  AnswerResult? _result;
  Object? _error;
  VoidCallback? _retry;

  Timer? _ticker;
  DateTime _deadline = DateTime.now();
  Duration _remaining = Duration.zero;

  ApiClient get _api => ref.read(apiClientProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _phase = _Phase.loading;
      _result = null;
    });
    try {
      final question = await _api.nextQuestion(widget.gameId);
      if (!mounted) return;
      setState(() {
        _question = question;
        _deadline = DateTime.now().add(question.remaining);
        _remaining = question.remaining;
        _phase = _Phase.asking;
      });
      _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
      if (question.position > 0 && _roundResults[question.position - 1] == null) _loadEarlierResults(question);
    } on ApiException catch (e) {
      // Nothing left to answer (e.g. the last question expired meanwhile): back to the game.
      if (e.code == 'no_question' || e.code == 'game_finished') {
        refreshGame(ref, widget.gameId);
        if (mounted) Navigator.of(context).pop();
        return;
      }
      _fail(e, _load);
    } catch (e) {
      _fail(e, _load);
    }
  }

  /// When the round is resumed in the middle, the progress boxes are filled from the game state.
  Future<void> _loadEarlierResults(Question question) async {
    try {
      final game = await _api.game(widget.gameId);
      final mine = game.rounds[question.roundIndex].myResults;
      if (!mounted) return;
      setState(() {
        for (var i = 0; i < question.position; i++) {
          _roundResults[i] = mine[i];
        }
      });
    } catch (_) {
      // Only cosmetic, the boxes stay empty.
    }
  }

  void _tick() {
    final remaining = _deadline.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      _submit(null);
    } else {
      setState(() => _remaining = remaining);
    }
  }

  Future<void> _submit(int? choice) async {
    if (_phase != _Phase.asking && _phase != _Phase.error) return;
    _ticker?.cancel();
    setState(() {
      _phase = _Phase.submitting;
      if (choice == null) _remaining = Duration.zero;
    });
    try {
      final result = await _api.answer(widget.gameId, choice);
      refreshGame(ref, widget.gameId);
      if (!mounted) return;
      setState(() {
        _result = result;
        _roundResults[_question!.position] = result.correct;
        _phase = _Phase.feedback;
      });
    } on ApiException catch (e) {
      // The server already closed this question (time ran out), so continue with the next one.
      if (e.code == 'no_open_question') return _load();
      _fail(e, () => _submit(choice));
    } catch (e) {
      _fail(e, () => _submit(choice));
    }
  }

  void _fail(Object error, VoidCallback retry) {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.error;
      _error = error;
      _retry = retry;
    });
  }

  void _next() {
    if (_result!.roundDone) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => RoundResultScreen(gameId: widget.gameId, roundIndex: _question!.roundIndex, continuePlay: true),
        ),
      );
    } else {
      _load();
    }
  }

  /// Results of the questions already answered in this round, for the progress boxes.
  final List<bool?> _roundResults = [null, null, null];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final question = _question;
    return PopScope(
      // Leaving is blocked while the timer runs. The server keeps counting anyway.
      canPop: _phase != _Phase.asking && _phase != _Phase.submitting,
      child: Paper(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            automaticallyImplyLeading: _phase == _Phase.feedback || _phase == _Phase.error,
            title: question == null
                ? null
                : Row(
                    children: [
                      CategoryBadge(categoryKey: question.category.key, size: 34),
                      const SizedBox(width: 10),
                      Flexible(child: Text(question.category.name, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
          ),
          body: switch (_phase) {
            _Phase.loading => const Center(child: CircularProgressIndicator()),
            _Phase.error => ErrorView(error: _error!, onRetry: _retry!),
            _ => _buildQuestion(context, l10n, question!),
          },
        ),
      ),
    );
  }

  Widget _buildQuestion(BuildContext context, AppLocalizations l10n, Question question) {
    final p = context.palette;
    final labels = question.answers ?? [l10n.answerTrue, l10n.answerFalse];
    final result = _result;
    final variant = const ['a', 'b', 'c'][question.position % 3];

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.questionProgress(question.position + 1, 3),
                              style: TextStyle(color: p.inkMuted, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          ResultDots(results: _roundResults),
                        ],
                      ),
                    ),
                    CountdownRing(remaining: _remaining, total: question.timeLimit),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  question.text,
                  style: TextStyle(fontFamily: serif, fontWeight: FontWeight.w500, fontSize: 23, height: 1.35, color: p.ink),
                ),
                const SizedBox(height: 24),
                for (var i = 0; i < labels.length; i++)
                  AnswerButton(
                    label: labels[i],
                    letter: answerLetter(i),
                    state: result == null
                        ? AnswerState.neutral
                        : revealedState(i, correctIndex: result.correctIndex, choice: result.choice),
                    onPressed: _phase == _Phase.asking ? () => _submit(i) : null,
                    // Only known after answering, and only if the opponent already played this question.
                    opponentMark: result?.opponent?.choice == i ? initialOf(question.opponent.nickname) : null,
                    opponentMarkLabel: l10n.opponentAnswerLabel(question.opponent.nickname),
                  ),
              ],
            ),
          ),
          if (result != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                children: [
                  Text(
                    result.correct
                        ? l10n.feedbackCorrect(variant)
                        : result.timedOut
                            ? l10n.feedbackTimeout
                            : l10n.feedbackWrong(variant),
                    style: context.text.headlineSmall!.copyWith(color: result.correct ? p.correct : p.wrong),
                  ),
                  if (opponentOutcome(l10n, question.opponent.nickname, result.opponent) case final text?)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(text, style: TextStyle(color: p.inkMuted)),
                    ),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _next, child: Text(l10n.next)),
                ],
              ),
            ),
          if (_phase == _Phase.submitting)
            const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        ],
      ),
    );
  }
}
