import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/models.dart';

/// Error returned by the server (`{"error": "code"}`) or raised for network problems.
class ApiException implements Exception {
  const ApiException(this.code, {this.statusCode});

  /// Server error code, or [network] when the server could not be reached.
  final String code;
  final int? statusCode;

  static const network = 'network';

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => 'ApiException($code, $statusCode)';
}

/// Thin wrapper around the REST API. One method per endpoint, no caching.
class ApiClient {
  ApiClient({required this.baseUrl, required this.locale, this.onUnauthorized, http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final String baseUrl;

  /// Language for texts from the server (questions, categories, notifications). Changes with the settings.
  String locale;
  final http.Client _http;

  /// Called when the server rejects the token.
  final void Function()? onUnauthorized;

  /// Bearer token of the current user, set after registration or when loaded from storage.
  String? token;

  static const _timeout = Duration(seconds: 15);

  Future<({User user, String token})> register(String nickname) async {
    final json = await _send('POST', '/users', body: {'nickname': nickname});
    return (user: User.fromJson(json['user'] as Map<String, dynamic>), token: json['token'] as String);
  }

  Future<User> me() async => User.fromJson(await _send('GET', '/me'));

  /// Registers the device for push notifications. [platform] is "android" or "ios".
  Future<void> savePushToken(String token, String platform) =>
      _send('PUT', '/me/push-token', body: {'token': token, 'platform': platform});

  Future<GameList> games() async => GameList.fromJson(await _send('GET', '/games'));

  Future<Game> game(int id) async => Game.fromJson(await _send('GET', '/games/$id'));

  Future<Game> challenge(String nickname, Difficulty difficulty) async => Game.fromJson(
      await _send('POST', '/games', body: {'opponentNickname': nickname, 'difficulty': difficulty.name}));

  Future<MatchResult> findRandomOpponent(Difficulty difficulty) async {
    final json = await _send('POST', '/matchmaking', body: {'difficulty': difficulty.name});
    if (json['status'] == 'queued') return const MatchResult();
    return MatchResult(game: Game.fromJson(json['game'] as Map<String, dynamic>));
  }

  Future<void> stopSearching() => _send('DELETE', '/matchmaking');

  Future<Game> chooseCategory(int gameId, String categoryKey) async =>
      Game.fromJson(await _send('POST', '/games/$gameId/category', body: {'categoryKey': categoryKey}));

  Future<Question> nextQuestion(int gameId) async =>
      Question.fromJson(await _send('POST', '/games/$gameId/question'));

  /// [choice] is the index of the tapped answer, or null when the timer ran out.
  /// For true/false questions 0 means "true" and 1 means "false".
  Future<AnswerResult> answer(int gameId, int? choice) async =>
      AnswerResult.fromJson(await _send('POST', '/games/$gameId/answer', body: {'choice': choice}));

  Future<Game> resign(int gameId) async => Game.fromJson(await _send('POST', '/games/$gameId/resign'));

  Future<Game> rematch(int gameId) async => Game.fromJson(await _send('POST', '/games/$gameId/rematch'));

  Future<Map<String, dynamic>> _send(String method, String path, {Object? body}) async {
    final request = http.Request(method, Uri.parse('$baseUrl$path'))
      ..headers['Accept'] = 'application/json'
      ..headers['Accept-Language'] = locale;
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await http.Response.fromStream(await _http.send(request).timeout(_timeout));
    } on SocketException {
      throw const ApiException(ApiException.network);
    } on http.ClientException {
      throw const ApiException(ApiException.network);
    } on TimeoutException {
      throw const ApiException(ApiException.network);
    }

    final decoded = response.body.isEmpty ? <String, dynamic>{} : _decode(response.body);
    if (response.statusCode == 401 && token != null) onUnauthorized?.call();
    if (response.statusCode >= 400) {
      throw ApiException(decoded['error'] as String? ?? 'server_error', statusCode: response.statusCode);
    }
    return decoded;
  }

  Map<String, dynamic> _decode(String body) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } on FormatException {
      throw const ApiException('server_error');
    }
  }
}
