import 'package:material_ui/material_ui.dart';

import '../../data/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../theme.dart';

/// Turns an error into a localized, user friendly message.
String errorMessage(BuildContext context, Object error) {
  final l10n = AppLocalizations.of(context);
  if (error is! ApiException) return l10n.errorServer;
  return switch (error.code) {
    ApiException.network => l10n.errorNetwork,
    'rate_limited' => l10n.errorRateLimited,
    'unauthorized' => l10n.errorSessionExpired,
    'invalid_nickname' => l10n.nicknameInvalid,
    'nickname_taken' => l10n.nicknameTaken,
    'user_not_found' => l10n.userNotFound,
    'cannot_play_yourself' => l10n.cannotPlayYourself,
    'game_finished' => l10n.errorGameFinished,
    'not_enough_questions' => l10n.errorNotEnoughQuestions,
    _ => l10n.errorServer,
  };
}

void showErrorSnackBar(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage(context, error))));
}

/// Full screen error message with a retry button.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final isOffline = error is ApiException && (error as ApiException).code == ApiException.network;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isOffline ? Icons.cloud_off : Icons.error_outline, size: 56, color: context.palette.inkMuted),
            const SizedBox(height: 16),
            Text(errorMessage(context, error), textAlign: TextAlign.center, style: context.text.bodyLarge),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(AppLocalizations.of(context).retry),
            ),
          ],
        ),
      ),
    );
  }
}
