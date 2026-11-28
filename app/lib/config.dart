import 'dart:io' show Platform;

/// The one place where the server address is configured.
///
/// Override at build time with `--dart-define=API_BASE_URL=https://quiz.example.com`.
/// Without it, the app talks to a server on the development machine:
/// the Android emulator reaches the host as 10.0.2.2, the iOS simulator as localhost.
String get apiBaseUrl {
  const fromEnvironment = String.fromEnvironment('API_BASE_URL');
  if (fromEnvironment.isNotEmpty) return fromEnvironment;
  return Platform.isAndroid ? 'http://10.0.2.2:3000' : 'http://localhost:3000';
}

/// How often open screens refresh while waiting for the opponent.
const pollInterval = Duration(seconds: 15);
