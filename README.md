# Just Another Quiz App

An asynchronous, turn-based 1v1 quiz game for Android and iOS with a small backend. The app is German only for now and is called "Die 100ste Quiz-App" there.

```
server/   Node.js + TypeScript + Fastify + SQLite (REST/JSON)
app/      Flutter app for Android and iOS (Riverpod, gen-l10n)
docker-compose.yml   runs the server in a container
```

## Game rules

- A game has 6 rounds with 3 questions each. Every question has a 20 second timer. A timeout counts as wrong.
- Multiple choice questions have 4 answers, true/false questions have 2. A round contains at most one true/false question.
- In each round the starting player picks one of 3 random categories and plays the 3 questions. Then the opponent plays the same 3 questions. The starting player alternates every round.
- Questions never repeat within a game. Whoever has more correct answers at the end wins. Equal scores are a draw.
- A player can resign at any time. If nobody moves for 7 days, the player whose turn it is loses.

## Server

Requirements: Node.js 20 or newer (tested with Node 22).

### Run locally

```bash
cd server
npm install
npm run seed
npm run dev
```

`npm run seed` imports `server/data/quizfragen_de.json` into `quizduel.db`. It can be run again at any time. Existing questions are updated by their `id`, nothing is duplicated. To import another file, pass its path: `npm run seed -- path/to/file.json`.

The server listens on `http://localhost:3000`. Check it with `curl http://localhost:3000/health`.

For a production-like run without `tsx`:

```bash
npm run build
npm run seed:dist -- data/quizfragen_de.json
npm start
```

Environment variables:

| Variable | Default | Meaning |
|---|---|---|
| `PORT` | `3000` | HTTP port |
| `HOST` | `0.0.0.0` | Bind address |
| `DB_PATH` | `quizduel.db` | SQLite file |
| `TRUST_PROXY` | `false` | Set to `true` behind a reverse proxy, so the rate limit sees the real client IP from `X-Forwarded-For` |

### Run with Docker Compose

From the repository root:

```bash
docker compose up -d --build
```

- The container imports the questions on every start (the import is idempotent) and then starts the server.
- The database lives in the named volume `quizduel-data`, so it survives restarts and rebuilds.
- The port is bound to `127.0.0.1:3000` and `TRUST_PROXY` is `true`, because the server is meant to sit behind your reverse proxy. TLS is up to the proxy.
- To change the published address or port, set `BIND_ADDRESS` and `PORT`, for example `BIND_ADDRESS=0.0.0.0 PORT=8080 docker compose up -d`. Only expose the port directly without a proxy if you also set `TRUST_PROXY` to `false`, otherwise clients could fake their IP for the rate limit.

Logs: `docker compose logs -f server`. Stop: `docker compose down` (add `-v` to also delete the database).

### Tests

```bash
cd server
npm test
```

The tests cover the game rules (round order, scoring, ties, timeouts, resigning, inactivity, question selection) and run full games against an in-memory database, plus a few HTTP checks (auth, rate limit).

## App

Requirements: Flutter 3.50 or newer (the app imports Material from the `material_ui` package, which replaced `package:flutter/material.dart`). Android builds need the Android SDK. iOS builds need macOS with Xcode and CocoaPods.

### Server address

The base URL is configured in one place, `app/lib/config.dart`. Without any setting the app uses a server on the development machine: `http://10.0.2.2:3000` on the Android emulator and `http://localhost:3000` on the iOS simulator. For a real server pass it at build time:

```bash
flutter run --dart-define=API_BASE_URL=https://quiz.example.com
```

Debug builds may use plain HTTP to reach a local server (Android: cleartext only in the debug manifest, iOS: `NSAllowsLocalNetworking`). Release builds need HTTPS.

### Run in development

Start the server first (see above), then:

```bash
cd app
flutter pub get
flutter run
```

Tests and static checks:

```bash
flutter analyze
flutter test
```

### Build for Android

```bash
cd app
flutter build apk --release --dart-define=API_BASE_URL=https://quiz.example.com
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. For the Play Store build an app bundle with `flutter build appbundle --release --dart-define=API_BASE_URL=...`. The application id is `de.quizduell.quiz_duel`.

Release builds are signed with the key described in `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). Without that file they fall back to the debug key. The file and all keystores are ignored by git. Usually the release workflow (see below) takes care of signing.

### Build for iOS

On macOS:

```bash
cd app
flutter pub get
open ios/Runner.xcworkspace
```

In Xcode select your team under Runner > Signing & Capabilities (bundle id `de.quizduell.quizDuel`, change it if needed). Then:

```bash
flutter build ipa --release --dart-define=API_BASE_URL=https://quiz.example.com
```

The archive ends up in `build/ios/archive`, the IPA in `build/ios/ipa`. To run on a connected device instead: `flutter run --release --dart-define=API_BASE_URL=...`.

### Code structure

```
lib/
  main.dart, app.dart     startup, theme, localization, first-launch routing
  config.dart             server address and poll interval
  l10n/                   app_de.arb and the generated AppLocalizations
  data/                   ApiClient (thin HTTP wrapper), TokenStorage (secure storage)
  domain/                 data classes for the API responses
  ui/                     providers, theme, screens/ and widgets/
```

### Visual identity

Deep ink blue on warm off-white (inverted in dark mode), with brass as the only accent color. Headlines, scores and questions use the serif Fraunces, the interface uses Source Sans 3. The logo is a small stack of cards with a question mark on top, a nod to the name. Answers carry the letters A to D, the timer is a round countdown, results are shown as small boxes, a revealed answer briefly lifts (right) or shakes (wrong), and the final score sits in a round seal.

- Colors, fonts and component styles live in `app/lib/ui/theme.dart` (`QuizPalette` holds the brand colors for light and dark).
- Brand widgets are in `app/lib/ui/widgets/` (`brand.dart`, `paper.dart`, `answer_button.dart`, `countdown_ring.dart`, `result_seal.dart`, `category_icon.dart`).
- The name under the launcher icon is set in `android/app/src/main/res/values/strings.xml` and as `CFBundleDisplayName` in `ios/Runner/Info.plist`. The in-app name is `appTitle` in `app_de.arb`. Internal identifiers (package name, application id `de.quizduell.quiz_duel`, bundle id) keep their old names, because changing the application id would make already installed APKs unable to update.
- Category icons are mapped from the language-neutral category keys in `category_icon.dart`.
- The fonts are bundled in `app/assets/fonts` as static, Latin-subset instances (Fraunces at weight 500 and 600 with SOFT 50, Source Sans 3 at 400, 600 and 700). The app makes no requests to font services. Characters outside the subset, such as Japanese, fall back to the system font.
- Launcher icons, the adaptive Android icon (with a monochrome layer for themed icons) and the launch screens use the same card stack as `LogoMark` in `brand.dart`. The launch screen colors are in `android/app/src/main/res/values*/colors.xml` and `ios/Runner/Assets.xcassets/LaunchBackground.colorset`.

## CI/CD

Both workflows live in `.github/workflows`.

**CI (`ci.yml`)** runs on every push to a branch and on pull requests:

- Server: `npm ci`, type check, tests, build.
- Docker: builds the server image, starts it and checks `/health` (which also proves the question import works).
- App: `flutter pub get`, checks that the generated localization files match `app_de.arb`, `flutter analyze`, `flutter test`.

**Release (`release.yml`)** runs when a version tag is pushed. It first runs the full CI, then builds a signed release APK and publishes it as a GitHub release, together with a SHA-256 checksum and generated release notes. Tags with a suffix such as `v1.1.0-beta.1` become pre-releases. The version name comes from the tag, the build number (Android `versionCode`) is the workflow run number, so it always increases.

To publish a release:

```bash
git tag v1.0.0
git push origin v1.0.0
```

Alternatively start it from GitHub: Actions > Release > Run workflow, pick the branch and enter a version such as `1.0.0`. The workflow then creates the tag `v1.0.0` on that branch and publishes the release the same way. A version whose tag already exists is rejected. Leaving the version empty only builds the APK as a downloadable workflow artifact without creating a release, which is handy to test the pipeline.

One-time setup under Settings > Secrets and variables > Actions:

| Name | Kind | Needed | Meaning |
|---|---|---|---|
| `API_BASE_URL` | Secret | For tag releases | HTTPS address of your server without a trailing slash, e.g. `https://quiz.example.com`. Kept out of the repository, although it ends up readable in the APK |
| `ANDROID_KEYSTORE_BASE64` | Secret | Recommended | Release keystore, base64 encoded |
| `ANDROID_KEYSTORE_PASSWORD` | Secret | With keystore | Keystore password |
| `ANDROID_KEY_ALIAS` | Secret | With keystore | Key alias |
| `ANDROID_KEY_PASSWORD` | Secret | With keystore | Key password |

Create a keystore once and keep it safe. Android only installs updates signed with the same key, so losing it means users have to uninstall the app:

```bash
keytool -genkeypair -v -keystore quizduell-release.jks -storetype PKCS12 -alias quizduell -keyalg RSA -keysize 4096 -validity 10000
```

Then store its base64 form in `ANDROID_KEYSTORE_BASE64`:

```bash
base64 -w0 quizduell-release.jks
```

(On macOS use `base64 -i quizduell-release.jks`.) With the PKCS12 format there is only one password, so `ANDROID_KEY_PASSWORD` is the same as `ANDROID_KEYSTORE_PASSWORD`. Create the keystore outside the repository, the `.gitignore` only covers keystores inside `app/android`. Without a keystore the pipeline still works, but signs with a throwaway debug key and says so in the release notes and the run log. A missing `API_BASE_URL` stops tag releases, because such an APK could not reach any server.

iOS builds are not part of the pipeline. They need macOS runners, an Apple developer account and signing certificates.

## REST API

All bodies are JSON. Every endpoint except `POST /users` and `GET /health` needs `Authorization: Bearer <token>`. Errors look like `{"error": "code"}` with a matching HTTP status. The server picks the question language from `Accept-Language` and falls back to `de`.

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/health` | | `{"ok": true}` |
| POST | `/users` | `{"nickname"}` | `201 {"user": {"id", "nickname"}, "token"}`. Rate limited to 10 per IP and hour. Errors: `invalid_nickname`, `nickname_taken`, `rate_limited` |
| GET | `/me` | | `{"id", "nickname"}` |
| GET | `/games` | | `{"yourTurn": [Game], "theirTurn": [Game], "finished": [Game], "searching": bool}`. Games in the list have no `rounds`. `finished` holds the latest 30 |
| POST | `/games` | `{"opponentNickname"}` | `201 Game`. Errors: `user_not_found`, `cannot_play_yourself` |
| POST | `/matchmaking` | | `{"status": "matched", "game": Game}` or `{"status": "queued"}` |
| DELETE | `/matchmaking` | | `204`, leaves the queue |
| GET | `/games/:id` | | `Game` |
| POST | `/games/:id/category` | `{"categoryKey"}` | `Game`. Only for the starting player while `nextAction` is `choose_category` |
| POST | `/games/:id/question` | | `Question`. Starts the 20 second timer. Calling it again returns the same question with the remaining time. Error `no_question` when nothing is left to answer |
| POST | `/games/:id/answer` | `{"choice": int or null}` | `{"correct", "timedOut", "choice", "correctIndex", "roundDone", "gameFinished"}`. `null` means the timer ran out |
| POST | `/games/:id/resign` | | `Game` |
| POST | `/games/:id/rematch` | | `201 Game`, a new game against the same opponent (finished games only) |

`Game`:

```json
{
  "id": 12, "status": "active", "endReason": null, "result": null,
  "opponent": {"id": 3, "nickname": "Anna"},
  "yourTurn": true, "nextAction": "choose_category",
  "categoryOptions": [{"key": "history", "name": "Geschichte"}],
  "currentRound": 0, "totalRounds": 6, "myScore": 0, "opponentScore": 0,
  "rounds": [{
    "index": 0, "category": null, "startedByMe": true,
    "myResults": [true, false, null], "opponentResults": [null, null, null],
    "questions": [{"position": 0, "type": "multiple", "text": "...", "answers": ["..."],
                   "correctIndex": 2, "myChoice": 1, "correct": false}]
  }],
  "createdAt": 1700000000000, "lastMoveAt": 1700000000000
}
```

- `status` is `active` or `finished`. `endReason` is `completed`, `resigned` or `inactive`. `result` is `won`, `lost` or `draw` from the caller's view.
- `nextAction` is `choose_category`, `answer`, `wait` or `none`. `categoryOptions` is only set for `choose_category`.
- `rounds[].questions` only contains questions the caller has already answered. `opponentResults` and the opponent's points of a round stay hidden (`null`) until the caller has played that round.

`Question`:

```json
{"roundIndex": 0, "position": 1, "category": {"key": "history", "name": "Geschichte"},
 "type": "multiple", "text": "...", "answers": ["A", "B", "C", "D"],
 "timeLimitMs": 20000, "remainingMs": 20000}
```

For multiple choice, `choice` is the index in `answers`. The server shuffles the answers when it serves a question and keeps that order for grading and for the later review. For true/false questions `answers` is `null`, the app shows its own localized labels, and `choice` 0 means true and 1 means false.

The correct answer is never part of a question. It is only sent in the answer response and in `rounds[].questions` after the caller has answered.

## Data model and question import

- `categories` holds a language-neutral `key` (for example `science_nature`) that doubles as translation key. `category_translations` holds the labels per locale.
- `questions` holds the language-neutral part: category, difficulty, type and, for true/false questions, the correct answer as a boolean (0/1). The words "Wahr" and "Falsch" are not stored.
- `question_translations` is keyed by `(question_id, locale)` and holds the question text and, for multiple choice, the correct answer plus the three wrong answers.
- The English category names from the file are mapped to keys and German labels in `server/src/seed/categories.ts`. Unknown names fall back to a generated key with the original name as label.
- Only the `de` locale is filled.

## Decisions on unclear points

- The player who creates a game starts round 1. With random matchmaking the player who just searched starts and the longest-waiting player gets the game in "Their turn". A rematch is started by whoever requests it.
- The server accepts an answer up to 2 seconds after the 20 seconds to cover network latency. Leaving the app during a question does not stop the timer. When the player comes back, the expired question counts as wrong.
- The opponent's results for a round are only shown after you played that round yourself, so the scores in the list can lag behind until then.
- Category options are 3 random categories that still have enough unused questions for a round. If no category has enough questions left, the game ends early and is scored normally. With the provided file this does not happen in practice.
- Nicknames are 3 to 16 characters (letters, digits, `_` and `-`) and unique regardless of case.
- An account only exists as its token on the device. Uninstalling the app loses the account. If the server rejects the token (for example after a database reset), the app goes back to the nickname screen.
- Resigning is possible at any time, also while waiting for the opponent.
- Matchmaking does not prevent two players from having several games against each other.
- The rate limit for registration is kept in memory per server process (10 per IP and hour).
- `quizfragen_de.json` is committed in `server/data`, since it is needed to run the game and its license allows sharing.

## Intentionally left out

Tournaments, leagues, ranks, coins, shops, ads, chat, achievements, daily challenges, friend lists, push notifications, account recovery, a language picker and an admin interface for questions.

## Extension points

**More languages.** On the server, add rows for the new locale to `question_translations` and `category_translations` (labels in `server/src/seed/categories.ts`, the import locale in `server/src/seed/seed.ts`) and add the locale to `supportedLocales` in `server/src/config.ts`. In the app, add `app/lib/l10n/app_<locale>.arb` with the same keys as `app_de.arb` and the locale to the `CFBundleLocalizations` list in `app/ios/Runner/Info.plist`. For a translated name under the launcher icon, add `app/android/app/src/main/res/values-<lang>/strings.xml` and an `InfoPlist.strings` file for that language in Xcode. Flutter then offers the locale automatically and the app sends it as `Accept-Language`.

**Push notifications.** Every game state change on the server goes through `server/src/services/events.ts` (`game_created`, `turn_changed`, `game_finished`). A push sender only needs to subscribe there with `onGameEvent` and store device tokens per user. In the app, polling lives in `app/lib/ui/widgets/poller.dart` (every 15 seconds and when the app returns to the foreground) and can be reduced once pushes exist.

## Credits

The questions come from the [Open Trivia Database](https://opentdb.com) and are licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). They were translated into German. The translated file in `server/data/quizfragen_de.json` is shared under the same license.

The fonts [Fraunces](https://github.com/undercasetype/Fraunces) and [Source Sans 3](https://github.com/adobe-fonts/source-sans) are licensed under the SIL Open Font License 1.1. The license texts are in `app/assets/fonts`.
