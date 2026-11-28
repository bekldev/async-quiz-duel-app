import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'Die 100ste Quiz-App'**
  String get appTitle;

  /// No description provided for @retry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

  /// No description provided for @next.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get next;

  /// No description provided for @errorNetwork.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung zum Server. Bitte prüfe deine Internetverbindung.'**
  String get errorNetwork;

  /// No description provided for @errorServer.
  ///
  /// In de, this message translates to:
  /// **'Der Server hat einen Fehler gemeldet. Bitte versuche es später erneut.'**
  String get errorServer;

  /// No description provided for @errorRateLimited.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Versuche. Bitte warte eine Weile.'**
  String get errorRateLimited;

  /// No description provided for @errorSessionExpired.
  ///
  /// In de, this message translates to:
  /// **'Deine Sitzung ist nicht mehr gültig. Bitte wähle erneut einen Nickname.'**
  String get errorSessionExpired;

  /// No description provided for @errorGameFinished.
  ///
  /// In de, this message translates to:
  /// **'Dieses Spiel ist bereits beendet.'**
  String get errorGameFinished;

  /// No description provided for @errorNotEnoughQuestions.
  ///
  /// In de, this message translates to:
  /// **'Auf dem Server sind nicht genug Fragen vorhanden.'**
  String get errorNotEnoughQuestions;

  /// No description provided for @nicknameTitle.
  ///
  /// In de, this message translates to:
  /// **'Wie sollen dich andere nennen?'**
  String get nicknameTitle;

  /// No description provided for @nicknameIntro.
  ///
  /// In de, this message translates to:
  /// **'Unter diesem Nickname können dich andere Spieler herausfordern. Ein Konto mit E-Mail oder Passwort brauchst du nicht.'**
  String get nicknameIntro;

  /// No description provided for @nicknameLabel.
  ///
  /// In de, this message translates to:
  /// **'Nickname'**
  String get nicknameLabel;

  /// No description provided for @nicknameHint.
  ///
  /// In de, this message translates to:
  /// **'3 bis 16 Zeichen, Buchstaben, Ziffern, _ und -'**
  String get nicknameHint;

  /// No description provided for @nicknameSubmit.
  ///
  /// In de, this message translates to:
  /// **'Los geht\'s'**
  String get nicknameSubmit;

  /// No description provided for @nicknameInvalid.
  ///
  /// In de, this message translates to:
  /// **'Der Nickname muss 3 bis 16 Zeichen lang sein und darf nur Buchstaben, Ziffern, _ und - enthalten.'**
  String get nicknameInvalid;

  /// No description provided for @nicknameTaken.
  ///
  /// In de, this message translates to:
  /// **'Dieser Nickname ist schon vergeben.'**
  String get nicknameTaken;

  /// No description provided for @gamesTitle.
  ///
  /// In de, this message translates to:
  /// **'Meine Spiele'**
  String get gamesTitle;

  /// No description provided for @sectionYourTurn.
  ///
  /// In de, this message translates to:
  /// **'Du bist am Zug'**
  String get sectionYourTurn;

  /// No description provided for @sectionTheirTurn.
  ///
  /// In de, this message translates to:
  /// **'Gegner am Zug'**
  String get sectionTheirTurn;

  /// No description provided for @sectionFinished.
  ///
  /// In de, this message translates to:
  /// **'Beendet'**
  String get sectionFinished;

  /// No description provided for @noGames.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Spiele'**
  String get noGames;

  /// No description provided for @noGamesHint.
  ///
  /// In de, this message translates to:
  /// **'Fordere jemanden per Nickname heraus oder lass dir einen zufälligen Gegner zuteilen.'**
  String get noGamesHint;

  /// No description provided for @newGame.
  ///
  /// In de, this message translates to:
  /// **'Neues Spiel'**
  String get newGame;

  /// No description provided for @searchingOpponent.
  ///
  /// In de, this message translates to:
  /// **'Suche zufälligen Gegner …'**
  String get searchingOpponent;

  /// No description provided for @stopSearching.
  ///
  /// In de, this message translates to:
  /// **'Suche beenden'**
  String get stopSearching;

  /// No description provided for @roundOf.
  ///
  /// In de, this message translates to:
  /// **'Runde {round} von {total}'**
  String roundOf(int round, int total);

  /// No description provided for @roundLabel.
  ///
  /// In de, this message translates to:
  /// **'Runde {round}'**
  String roundLabel(int round);

  /// No description provided for @score.
  ///
  /// In de, this message translates to:
  /// **'{mine} : {theirs}'**
  String score(int mine, int theirs);

  /// No description provided for @resultWon.
  ///
  /// In de, this message translates to:
  /// **'Gewonnen!'**
  String get resultWon;

  /// No description provided for @resultLost.
  ///
  /// In de, this message translates to:
  /// **'Verloren'**
  String get resultLost;

  /// No description provided for @resultDraw.
  ///
  /// In de, this message translates to:
  /// **'Unentschieden'**
  String get resultDraw;

  /// No description provided for @newGameTitle.
  ///
  /// In de, this message translates to:
  /// **'Neues Spiel'**
  String get newGameTitle;

  /// No description provided for @randomOpponent.
  ///
  /// In de, this message translates to:
  /// **'Zufälliger Gegner'**
  String get randomOpponent;

  /// No description provided for @randomOpponentInfo.
  ///
  /// In de, this message translates to:
  /// **'Du wirst mit dem Spieler verbunden, der am längsten wartet.'**
  String get randomOpponentInfo;

  /// No description provided for @queued.
  ///
  /// In de, this message translates to:
  /// **'Du bist in der Warteschlange. Sobald sich ein Gegner findet, erscheint das Spiel in deiner Liste.'**
  String get queued;

  /// No description provided for @challengeByNickname.
  ///
  /// In de, this message translates to:
  /// **'Gegner per Nickname'**
  String get challengeByNickname;

  /// No description provided for @opponentNicknameLabel.
  ///
  /// In de, this message translates to:
  /// **'Nickname des Gegners'**
  String get opponentNicknameLabel;

  /// No description provided for @challenge.
  ///
  /// In de, this message translates to:
  /// **'Herausfordern'**
  String get challenge;

  /// No description provided for @difficultyLabel.
  ///
  /// In de, this message translates to:
  /// **'Schwierigkeit der Fragen'**
  String get difficultyLabel;

  /// Name of a question difficulty. level is mixed, easy, medium or hard.
  ///
  /// In de, this message translates to:
  /// **'{level, select, easy{Leicht} medium{Mittel} hard{Schwer} other{Gemischt}}'**
  String difficultyName(String level);

  /// No description provided for @userNotFound.
  ///
  /// In de, this message translates to:
  /// **'Es gibt keinen Spieler mit diesem Nickname.'**
  String get userNotFound;

  /// No description provided for @cannotPlayYourself.
  ///
  /// In de, this message translates to:
  /// **'Du kannst nicht gegen dich selbst spielen.'**
  String get cannotPlayYourself;

  /// No description provided for @versus.
  ///
  /// In de, this message translates to:
  /// **'Du gegen {opponent}'**
  String versus(String opponent);

  /// No description provided for @you.
  ///
  /// In de, this message translates to:
  /// **'Du'**
  String get you;

  /// No description provided for @chooseCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie wählen'**
  String get chooseCategory;

  /// No description provided for @play.
  ///
  /// In de, this message translates to:
  /// **'Runde spielen'**
  String get play;

  /// No description provided for @waitingForOpponent.
  ///
  /// In de, this message translates to:
  /// **'{opponent} ist am Zug'**
  String waitingForOpponent(String opponent);

  /// No description provided for @resign.
  ///
  /// In de, this message translates to:
  /// **'Aufgeben'**
  String get resign;

  /// No description provided for @resignConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Spiel aufgeben?'**
  String get resignConfirmTitle;

  /// No description provided for @resignConfirmText.
  ///
  /// In de, this message translates to:
  /// **'Wenn du aufgibst, gewinnt dein Gegner das Spiel.'**
  String get resignConfirmText;

  /// No description provided for @categoryTitle.
  ///
  /// In de, this message translates to:
  /// **'Wähle eine Kategorie'**
  String get categoryTitle;

  /// No description provided for @categoryHint.
  ///
  /// In de, this message translates to:
  /// **'{opponent} bekommt danach dieselben drei Fragen.'**
  String categoryHint(String opponent);

  /// No description provided for @questionProgress.
  ///
  /// In de, this message translates to:
  /// **'Frage {number} von {total}'**
  String questionProgress(int number, int total);

  /// No description provided for @secondsLeft.
  ///
  /// In de, this message translates to:
  /// **'{seconds} s'**
  String secondsLeft(int seconds);

  /// No description provided for @answerTrue.
  ///
  /// In de, this message translates to:
  /// **'Wahr'**
  String get answerTrue;

  /// No description provided for @answerFalse.
  ///
  /// In de, this message translates to:
  /// **'Falsch'**
  String get answerFalse;

  /// Short praise after a right answer, varies per question.
  ///
  /// In de, this message translates to:
  /// **'{variant, select, a{Richtig!} b{Genau!} other{Stimmt!}}'**
  String feedbackCorrect(String variant);

  /// Short reaction after a wrong answer, varies per question.
  ///
  /// In de, this message translates to:
  /// **'{variant, select, a{Leider falsch} b{Knapp daneben} other{Nicht ganz}}'**
  String feedbackWrong(String variant);

  /// No description provided for @opponentWasRight.
  ///
  /// In de, this message translates to:
  /// **'{opponent} lag richtig.'**
  String opponentWasRight(String opponent);

  /// No description provided for @opponentWasWrong.
  ///
  /// In de, this message translates to:
  /// **'{opponent} lag falsch.'**
  String opponentWasWrong(String opponent);

  /// No description provided for @opponentTimedOut.
  ///
  /// In de, this message translates to:
  /// **'Bei {opponent} ist die Zeit abgelaufen.'**
  String opponentTimedOut(String opponent);

  /// Accessibility label of the marker on the answer the opponent chose.
  ///
  /// In de, this message translates to:
  /// **'Antwort von {opponent}'**
  String opponentAnswerLabel(String opponent);

  /// No description provided for @feedbackTimeout.
  ///
  /// In de, this message translates to:
  /// **'Zeit abgelaufen'**
  String get feedbackTimeout;

  /// No description provided for @roundResultTitle.
  ///
  /// In de, this message translates to:
  /// **'Runde {round}'**
  String roundResultTitle(int round);

  /// No description provided for @opponentNotPlayedYet.
  ///
  /// In de, this message translates to:
  /// **'{opponent} hat diese Runde noch nicht gespielt.'**
  String opponentNotPlayedYet(String opponent);

  /// No description provided for @opponentResult.
  ///
  /// In de, this message translates to:
  /// **'{opponent}:'**
  String opponentResult(String opponent);

  /// No description provided for @backToGames.
  ///
  /// In de, this message translates to:
  /// **'Zur Spielübersicht'**
  String get backToGames;

  /// No description provided for @endReasonResignedByYou.
  ///
  /// In de, this message translates to:
  /// **'Du hast aufgegeben.'**
  String get endReasonResignedByYou;

  /// No description provided for @endReasonResignedByOpponent.
  ///
  /// In de, this message translates to:
  /// **'{opponent} hat aufgegeben.'**
  String endReasonResignedByOpponent(String opponent);

  /// No description provided for @endReasonInactiveYou.
  ///
  /// In de, this message translates to:
  /// **'Du hast 7 Tage lang nicht gespielt.'**
  String get endReasonInactiveYou;

  /// No description provided for @endReasonInactiveOpponent.
  ///
  /// In de, this message translates to:
  /// **'{opponent} hat 7 Tage lang nicht gespielt.'**
  String endReasonInactiveOpponent(String opponent);

  /// No description provided for @rematch.
  ///
  /// In de, this message translates to:
  /// **'Revanche'**
  String get rematch;

  /// No description provided for @settingsTitle.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get settingsTitle;

  /// No description provided for @languageTitle.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get languageTitle;

  /// No description provided for @languageSystem.
  ///
  /// In de, this message translates to:
  /// **'Gerätesprache'**
  String get languageSystem;

  /// No description provided for @aboutTitle.
  ///
  /// In de, this message translates to:
  /// **'Über diese App'**
  String get aboutTitle;

  /// No description provided for @aboutText.
  ///
  /// In de, this message translates to:
  /// **'Noch eine Quiz-App, ja. Hier forderst du andere heraus, und ihr beantwortet abwechselnd dieselben Fragen aus verschiedenen Kategorien.'**
  String get aboutText;

  /// No description provided for @aboutCreditsTitle.
  ///
  /// In de, this message translates to:
  /// **'Fragen'**
  String get aboutCreditsTitle;

  /// No description provided for @aboutCredits.
  ///
  /// In de, this message translates to:
  /// **'Die Fragen stammen aus der Open Trivia Database (opentdb.com) und stehen unter der Lizenz Creative Commons Namensnennung – Weitergabe unter gleichen Bedingungen 4.0 International (CC BY-SA 4.0). Sie wurden ins Deutsche übersetzt.'**
  String get aboutCredits;

  /// No description provided for @aboutLicenseUrl.
  ///
  /// In de, this message translates to:
  /// **'https://creativecommons.org/licenses/by-sa/4.0/deed.de'**
  String get aboutLicenseUrl;

  /// No description provided for @aboutLoggedInAs.
  ///
  /// In de, this message translates to:
  /// **'Angemeldet als {nickname}'**
  String aboutLoggedInAs(String nickname);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
