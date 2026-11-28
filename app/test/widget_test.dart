import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_duel/app.dart';
import 'package:quiz_duel/domain/models.dart';
import 'package:quiz_duel/data/api_client.dart';
import 'package:quiz_duel/data/settings_storage.dart';
import 'package:quiz_duel/l10n/app_localizations.dart';
import 'package:quiz_duel/ui/screens/game_list_screen.dart';
import 'package:quiz_duel/ui/screens/question_screen.dart';
import 'package:quiz_duel/ui/screens/round_result_screen.dart';
import 'package:quiz_duel/ui/screens/settings_screen.dart';
import 'package:quiz_duel/ui/providers.dart';
import 'package:quiz_duel/ui/theme.dart';

Map<String, dynamic> gameJson({required int id, required String opponent, bool yourTurn = true, String? result}) => {
      'id': id,
      'status': result == null ? 'active' : 'finished',
      'endReason': result == null ? null : 'completed',
      'result': result,
      'opponent': {'id': id + 100, 'nickname': opponent},
      'yourTurn': yourTurn,
      'nextAction': yourTurn ? 'answer' : 'wait',
      'currentRound': 1,
      'totalRounds': 6,
      'myScore': 4,
      'opponentScore': 2,
      'createdAt': 0,
      'lastMoveAt': 0,
    };

/// Wraps [child] in the app's providers and localization with a fake server.
Widget harness(Widget child, Future<http.Response> Function(http.Request) server, {Locale locale = const Locale('de')}) {
  final api = ApiClient(baseUrl: 'http://test', locale: 'de', httpClient: MockClient(server))..token = 't';
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [apiClientProvider.overrideWithValue(api)],
    child: MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      home: child,
    ),
  );
}

http.Response json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  testWidgets('game list shows the three sections', (tester) async {
    await tester.pumpWidget(harness(const GameListScreen(), (request) async {
      return json({
        'yourTurn': [gameJson(id: 1, opponent: 'Anna')],
        'theirTurn': [gameJson(id: 2, opponent: 'Ben', yourTurn: false)],
        'finished': [gameJson(id: 3, opponent: 'Cleo', yourTurn: false, result: 'won')],
        'searching': true,
      });
    }));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1)); // the search spinner never settles

    expect(find.text('Du bist am Zug'), findsOneWidget);
    expect(find.text('Gegner am Zug'), findsOneWidget);
    expect(find.text('Beendet'), findsOneWidget);
    expect(find.text('Anna'), findsOneWidget);
    expect(find.text('Gewonnen!'), findsOneWidget);
    expect(find.text('Suche zufälligen Gegner …'), findsOneWidget);
  });

  testWidgets('shows a retry button when the server is unreachable', (tester) async {
    var calls = 0;
    await tester.pumpWidget(harness(const GameListScreen(), (request) async {
      calls++;
      throw http.ClientException('offline');
    }));
    await tester.pumpAndSettle();

    expect(find.textContaining('Keine Verbindung'), findsOneWidget);
    await tester.tap(find.text('Erneut versuchen'));
    await tester.pumpAndSettle();
    expect(calls, 2);
  });

  testWidgets('true/false question uses localized labels and highlights the correct answer', (tester) async {
    Object? sentChoice;
    await tester.pumpWidget(harness(const QuestionScreen(gameId: 1), (request) async {
      if (request.url.path.endsWith('/question')) {
        return json({
          'roundIndex': 0,
          'position': 0,
          'category': {'key': 'animals', 'name': 'Tiere'},
          'type': 'boolean',
          'text': 'Ein Oktopus hat drei Herzen.',
          'answers': null,
          'timeLimitMs': 20000,
          'remainingMs': 20000,
          'opponent': {'id': 7, 'nickname': 'Ben'},
        });
      }
      sentChoice = (jsonDecode(request.body) as Map)['choice'];
      return json({
        'correct': false,
        'timedOut': false,
        'choice': 1,
        'correctIndex': 0,
        'roundDone': false,
        'gameFinished': false,
        'opponent': {'choice': 0, 'correct': true},
      });
    }));
    await tester.pump();
    await tester.pump();

    expect(find.text('Ein Oktopus hat drei Herzen.'), findsOneWidget);
    expect(find.text('Wahr'), findsOneWidget);
    expect(find.text('Falsch'), findsOneWidget);
    expect(find.text('20'), findsOneWidget); // countdown

    await tester.tap(find.text('Falsch'));
    await tester.pump();
    await tester.pump();

    expect(sentChoice, 1);
    expect(find.text('Leider falsch'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget); // "Wahr" is marked as correct
    expect(find.byIcon(Icons.close), findsOneWidget);
    // The opponent picked "Wahr": their initial marks that answer.
    expect(find.text('B'), findsOneWidget);
    expect(find.text('Ben lag richtig.'), findsOneWidget);
  });

  testWidgets('shows English texts for an English device', (tester) async {
    await tester.pumpWidget(harness(const GameListScreen(), (request) async {
      return json({
        'yourTurn': [gameJson(id: 1, opponent: 'Anna')],
        'theirTurn': <Object>[],
        'finished': [gameJson(id: 3, opponent: 'Cleo', yourTurn: false, result: 'won')],
        'searching': false,
      });
    }, locale: const Locale('en')));
    await tester.pumpAndSettle();

    expect(find.text('Just Another Quiz App'), findsOneWidget);
    expect(find.text('Your turn'), findsOneWidget);
    expect(find.text('You won!'), findsOneWidget);
  });

  testWidgets('"Next" after a round goes back to the overview, never straight to the category choice', (tester) async {
    // The server says the user starts the next round. The app must still not open the category screen
    // from the round result, since that screen may be showing an outdated state.
    final game = gameJson(id: 1, opponent: 'Anna')
      ..['nextAction'] = 'choose_category'
      ..['categoryOptions'] = [
        {'key': 'art', 'name': 'Kunst'},
      ]
      ..['rounds'] = [
        {
          'index': 0,
          'category': {'key': 'art', 'name': 'Kunst'},
          'startedByMe': false,
          'myResults': [true, true, false],
          'opponentResults': [true, false, false],
          'questions': <Object>[],
        },
      ];
    await tester.pumpWidget(harness(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const RoundResultScreen(gameId: 1, roundIndex: 0, continuePlay: true),
            )),
            child: const Text('open'),
          ),
        ),
      ),
      (request) async => json(game),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Runde 1'), findsOneWidget);

    await tester.tap(find.text('Weiter'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    expect(find.text('Wähle eine Kategorie'), findsNothing);
  });

  testWidgets('the language can be changed in the settings and is saved', (tester) async {
    final storage = _MemorySettings();
    final api = ApiClient(baseUrl: 'http://test', locale: 'de', httpClient: MockClient((_) async => json({})));
    await tester.pumpWidget(ProviderScope(
      retry: (_, _) => null,
      overrides: [
        apiClientProvider.overrideWithValue(api),
        settingsStorageProvider.overrideWithValue(storage),
        savedLanguageProvider.overrideWithValue('de'),
        sessionProvider.overrideWith(() => _NoSession()),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          final language = ref.watch(languageProvider);
          return MaterialApp(
            locale: language == null ? null : Locale(language),
            localizationsDelegates: localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const SettingsScreen(),
          );
        },
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Einstellungen'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(api.locale, 'en'); // questions and notifications follow the new language
    expect(storage.saved, 'en');

    await tester.tap(find.text('Device language'));
    await tester.pumpAndSettle();
    expect(storage.saved, isNull);
  });
}

class _MemorySettings implements SettingsStorage {
  String? saved;

  @override
  Future<String?> language() async => saved;

  @override
  Future<void> setLanguage(String? code) async => saved = code;
}

class _NoSession extends SessionNotifier {
  @override
  Future<User?> build() async => null;
}
