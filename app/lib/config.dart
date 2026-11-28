import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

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

/// Firebase project settings for push notifications, passed at build time with
/// `--dart-define=FIREBASE_...` (see README). Without them the app runs without push notifications.
FirebaseOptions? get firebaseOptions {
  const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  const senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  const androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  const iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  if (apiKey.isEmpty || projectId.isEmpty || senderId.isEmpty) return null;
  final appId = Platform.isIOS ? iosAppId : androidAppId;
  if (appId.isEmpty) return null;
  return FirebaseOptions(apiKey: apiKey, appId: appId, messagingSenderId: senderId, projectId: projectId);
}

/// How often open screens refresh while waiting for the opponent.
const pollInterval = Duration(seconds: 15);
