import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/error_view.dart';
import '../widgets/fade_in.dart';
import '../widgets/paper.dart';

/// First launch: the user picks a nickname and gets an anonymous account.
class NicknameScreen extends ConsumerStatefulWidget {
  const NicknameScreen({super.key});

  @override
  ConsumerState<NicknameScreen> createState() => _NicknameScreenState();
}

class _NicknameScreenState extends ConsumerState<NicknameScreen> {
  static final _pattern = RegExp(r'^[\p{L}\p{N}_-]{3,16}$', unicode: true);

  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;
  String? _serverError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverError = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(sessionProvider.notifier).register(_controller.text.trim());
    } catch (e) {
      if (mounted) setState(() => _serverError = errorMessage(context, e));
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
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FadeIn(child: LogoMark(size: 76)),
                    const SizedBox(height: 20),
                    FadeIn(index: 1, child: Wordmark(title: l10n.appTitle, fontSize: 44)),
                    const SizedBox(height: 32),
                    FadeIn(index: 2, child: Text(l10n.nicknameTitle, style: context.text.headlineSmall)),
                    const SizedBox(height: 8),
                    FadeIn(index: 2, child: Text(l10n.nicknameIntro, style: TextStyle(color: p.inkMuted))),
                    const SizedBox(height: 24),
                    FadeIn(
                      index: 3,
                      child: TextFormField(
                        controller: _controller,
                        autofocus: true,
                        maxLength: 16,
                        textInputAction: TextInputAction.done,
                        style: const TextStyle(fontSize: 18),
                        decoration: InputDecoration(
                          labelText: l10n.nicknameLabel,
                          helperText: l10n.nicknameHint,
                          errorText: _serverError,
                          errorMaxLines: 3,
                        ),
                        validator: (value) =>
                            _pattern.hasMatch(value?.trim() ?? '') ? null : l10n.nicknameInvalid,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FadeIn(
                      index: 4,
                      child: FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? SizedBox.square(
                                dimension: 24, child: CircularProgressIndicator(color: p.paper, strokeWidth: 2.5))
                            : Text(l10n.nicknameSubmit),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
