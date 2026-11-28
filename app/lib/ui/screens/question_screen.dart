import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/api_client.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/answer_button.dart';
import '../widgets/error_view.dart';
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
    } on ApiException catch (e) {
      // Nothing left to answer (e.g. the last question expired meanwhile): back to the game.
      if (e.code == 'no_question' || e.code == 'game_finished') {
        if (mounted) Navigator.of(context).pop();
        return;
      }
      _fail(e, _load);
    } catch (e) {
      _fail(e, _load);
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
      if (!mounted) return;
      setState(() {
        _result = result;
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final question = _question;
    return PopScope(
      // Leaving is blocked while the timer runs. The server keeps counting anyway.
      canPop: _phase != _Phase.asking && _phase != _Phase.submitting,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: _phase == _Phase.feedback || _phase == _Phase.error,
          title: question == null
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.questionProgress(question.position + 1, 3)),
                    Text(question.category.name, style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
        ),
        body: switch (_phase) {
          _Phase.loading => const Center(child: CircularProgressIndicator()),
          _Phase.error => ErrorView(error: _error!, onRetry: _retry!),
          _ => _buildQuestion(context, question!),
        },
      ),
    );
  }

  Widget _buildQuestion(BuildContext context, Question question) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final labels = question.answers ?? [l10n.answerTrue, l10n.answerFalse];
    final result = _result;
    final seconds = (_remaining.inMilliseconds / 1000).ceil();
    final urgent = seconds <= 5;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(
            value: _remaining.inMilliseconds / question.timeLimit.inMilliseconds,
            minHeight: 8,
            color: urgent ? colors.error : null,
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.secondsLeft(seconds),
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(color: urgent ? colors.error : null, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(question.text, style: textTheme.titleLarge, textAlign: TextAlign.center),
                  ),
                ),
                const SizedBox(height: 16),
                for (var i = 0; i < labels.length; i++)
                  AnswerButton(
                    label: labels[i],
                    state: result == null
                        ? AnswerState.neutral
                        : revealedState(i, correctIndex: result.correctIndex, choice: result.choice),
                    onPressed: _phase == _Phase.asking ? () => _submit(i) : null,
                  ),
              ],
            ),
          ),
          if (result != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    result.correct
                        ? l10n.feedbackCorrect
                        : result.timedOut
                            ? l10n.feedbackTimeout
                            : l10n.feedbackWrong,
                    style: textTheme.titleLarge?.copyWith(color: result.correct ? colors.correct : colors.error),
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
