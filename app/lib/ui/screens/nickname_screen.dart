import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../widgets/error_view.dart';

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
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.quiz, size: 80, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 16),
                  Text(l10n.nicknameTitle,
                      style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(l10n.nicknameIntro, textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _controller,
                    autofocus: true,
                    maxLength: 16,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l10n.nicknameLabel,
                      helperText: l10n.nicknameHint,
                      errorText: _serverError,
                      errorMaxLines: 3,
                    ),
                    validator: (value) => _pattern.hasMatch(value?.trim() ?? '') ? null : l10n.nicknameInvalid,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator())
                        : Text(l10n.nicknameSubmit),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
