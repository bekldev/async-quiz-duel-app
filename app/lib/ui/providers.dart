import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config.dart';
import '../data/api_client.dart';
import '../data/token_storage.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';

final tokenStorageProvider = Provider((ref) => const TokenStorage());

final apiClientProvider = Provider(
  (ref) => ApiClient(
    baseUrl: apiBaseUrl,
    locale: _supportedLanguage(),
    onUnauthorized: () => ref.read(sessionProvider.notifier).signOut(),
  ),
);

/// The logged in user, or null if no nickname was chosen yet.
final sessionProvider = AsyncNotifierProvider<SessionNotifier, User?>(SessionNotifier.new);

class SessionNotifier extends AsyncNotifier<User?> {
  @override
  Future<User?> build() async {
    final token = await ref.read(tokenStorageProvider).read();
    if (token == null) return null;
    final api = ref.read(apiClientProvider)..token = token;
    try {
      return await api.me();
    } on ApiException catch (e) {
      if (e.isUnauthorized) return null; // signOut() already cleared the token
      rethrow;
    }
  }

  Future<void> register(String nickname) async {
    final api = ref.read(apiClientProvider);
    final result = await api.register(nickname);
    await ref.read(tokenStorageProvider).write(result.token);
    api.token = result.token;
    state = AsyncData(result.user);
  }

  /// Called when the server no longer accepts the token, e.g. after a database reset.
  Future<void> signOut() async {
    ref.read(apiClientProvider).token = null;
    await ref.read(tokenStorageProvider).clear();
    state = const AsyncData(null);
  }
}

final gameListProvider = FutureProvider.autoDispose<GameList>((ref) => ref.watch(apiClientProvider).games());

final gameProvider = FutureProvider.autoDispose.family<Game, int>((ref, id) => ref.watch(apiClientProvider).game(id));

/// The device language if the app supports it, otherwise German. Sent to the server for question texts.
String _supportedLanguage() {
  final device = PlatformDispatcher.instance.locale.languageCode;
  final supported = AppLocalizations.supportedLocales.map((l) => l.languageCode);
  return supported.contains(device) ? device : 'de';
}
