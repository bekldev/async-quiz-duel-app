import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';
import 'screens/game_screen.dart';

/// Lets code outside the widget tree (push notifications) open screens.
final navigatorKey = GlobalKey<NavigatorState>();

/// Opens a game and refreshes the game list when the user comes back.
Future<void> openGame(BuildContext context, WidgetRef ref, int gameId, {bool replace = false}) async {
  final route = MaterialPageRoute<void>(builder: (_) => GameScreen(gameId: gameId));
  final navigator = Navigator.of(context);
  if (replace) {
    await navigator.pushReplacement(route);
  } else {
    await navigator.push(route);
  }
  ref.invalidate(gameListProvider);
}
