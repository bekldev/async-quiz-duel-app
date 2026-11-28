import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../config.dart';
import 'api_client.dart';

/// Registers the device for push notifications and reacts to incoming ones.
/// Everything here is optional: without Firebase settings or permission the app simply keeps polling.
class PushService {
  PushService(this._api, {required this.onOpenGame, required this.onGameChanged});

  final ApiClient _api;

  /// The user tapped a notification about this game.
  final void Function(int gameId) onOpenGame;

  /// A notification about this game arrived while the app was open.
  final void Function(int gameId) onGameChanged;

  bool _started = false;
  String? _token;

  /// Sends the token again, e.g. after the language changed, so notifications follow the new language.
  Future<void> refreshRegistration() async {
    final token = _token;
    if (token != null) await _register(token);
  }

  Future<void> start() async {
    final options = firebaseOptions;
    if (options == null || _started) return;
    _started = true;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: options);
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      // Classic FCM registration tokens, which the server sends to through the FCM HTTP v1 API.
      // firebase_messaging 17 also offers FID based registration (register/onRegistered),
      // which would need a different send call on the server.
      // ignore: deprecated_member_use
      messaging.onTokenRefresh.listen(_register);
      FirebaseMessaging.onMessage.listen((message) => _withGameId(message, onGameChanged));
      FirebaseMessaging.onMessageOpenedApp.listen((message) => _withGameId(message, onOpenGame));
      final initial = await messaging.getInitialMessage();
      if (initial != null) _withGameId(initial, onOpenGame);

      // On iOS the token is only available once APNs has registered the device;
      // if that is not done yet, onTokenRefresh delivers it later.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null) await _register(token);
    } catch (e) {
      debugPrint('Push notifications are not available: $e');
    }
  }

  Future<void> _register(String token) async {
    _token = token;
    try {
      await _api.savePushToken(token, Platform.isIOS ? 'ios' : 'android');
    } catch (e) {
      debugPrint('Could not register push token: $e');
    }
  }

  void _withGameId(RemoteMessage message, void Function(int) action) {
    final id = int.tryParse(message.data['gameId']?.toString() ?? '');
    if (id != null) action(id);
  }
}
