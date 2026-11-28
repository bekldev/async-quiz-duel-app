// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Die 100ste Quiz-App';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get next => 'Weiter';

  @override
  String get errorNetwork =>
      'Keine Verbindung zum Server. Bitte prüfe deine Internetverbindung.';

  @override
  String get errorServer =>
      'Der Server hat einen Fehler gemeldet. Bitte versuche es später erneut.';

  @override
  String get errorRateLimited => 'Zu viele Versuche. Bitte warte eine Weile.';

  @override
  String get errorSessionExpired =>
      'Deine Sitzung ist nicht mehr gültig. Bitte wähle erneut einen Nickname.';

  @override
  String get errorGameFinished => 'Dieses Spiel ist bereits beendet.';

  @override
  String get errorNotEnoughQuestions =>
      'Auf dem Server sind nicht genug Fragen vorhanden.';

  @override
  String get nicknameTitle => 'Wie sollen dich andere nennen?';

  @override
  String get nicknameIntro =>
      'Unter diesem Nickname können dich andere Spieler herausfordern. Ein Konto mit E-Mail oder Passwort brauchst du nicht.';

  @override
  String get nicknameLabel => 'Nickname';

  @override
  String get nicknameHint => '3 bis 16 Zeichen, Buchstaben, Ziffern, _ und -';

  @override
  String get nicknameSubmit => 'Los geht\'s';

  @override
  String get nicknameInvalid =>
      'Der Nickname muss 3 bis 16 Zeichen lang sein und darf nur Buchstaben, Ziffern, _ und - enthalten.';

  @override
  String get nicknameTaken => 'Dieser Nickname ist schon vergeben.';

  @override
  String get gamesTitle => 'Meine Spiele';

  @override
  String get sectionYourTurn => 'Du bist am Zug';

  @override
  String get sectionTheirTurn => 'Gegner am Zug';

  @override
  String get sectionFinished => 'Beendet';

  @override
  String get noGames => 'Noch keine Spiele';

  @override
  String get noGamesHint =>
      'Fordere jemanden per Nickname heraus oder lass dir einen zufälligen Gegner zuteilen.';

  @override
  String get newGame => 'Neues Spiel';

  @override
  String get searchingOpponent => 'Suche zufälligen Gegner …';

  @override
  String get stopSearching => 'Suche beenden';

  @override
  String roundOf(int round, int total) {
    return 'Runde $round von $total';
  }

  @override
  String roundLabel(int round) {
    return 'Runde $round';
  }

  @override
  String score(int mine, int theirs) {
    return '$mine : $theirs';
  }

  @override
  String get resultWon => 'Gewonnen!';

  @override
  String get resultLost => 'Verloren';

  @override
  String get resultDraw => 'Unentschieden';

  @override
  String get newGameTitle => 'Neues Spiel';

  @override
  String get randomOpponent => 'Zufälliger Gegner';

  @override
  String get randomOpponentInfo =>
      'Du wirst mit dem Spieler verbunden, der am längsten wartet.';

  @override
  String get queued =>
      'Du bist in der Warteschlange. Sobald sich ein Gegner findet, erscheint das Spiel in deiner Liste.';

  @override
  String get challengeByNickname => 'Gegner per Nickname';

  @override
  String get opponentNicknameLabel => 'Nickname des Gegners';

  @override
  String get challenge => 'Herausfordern';

  @override
  String get difficultyLabel => 'Schwierigkeit der Fragen';

  @override
  String difficultyName(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      'easy': 'Leicht',
      'medium': 'Mittel',
      'hard': 'Schwer',
      'other': 'Gemischt',
    });
    return '$_temp0';
  }

  @override
  String get userNotFound => 'Es gibt keinen Spieler mit diesem Nickname.';

  @override
  String get cannotPlayYourself => 'Du kannst nicht gegen dich selbst spielen.';

  @override
  String versus(String opponent) {
    return 'Du gegen $opponent';
  }

  @override
  String get you => 'Du';

  @override
  String get chooseCategory => 'Kategorie wählen';

  @override
  String get play => 'Runde spielen';

  @override
  String waitingForOpponent(String opponent) {
    return '$opponent ist am Zug';
  }

  @override
  String get resign => 'Aufgeben';

  @override
  String get resignConfirmTitle => 'Spiel aufgeben?';

  @override
  String get resignConfirmText =>
      'Wenn du aufgibst, gewinnt dein Gegner das Spiel.';

  @override
  String get categoryTitle => 'Wähle eine Kategorie';

  @override
  String categoryHint(String opponent) {
    return '$opponent bekommt danach dieselben drei Fragen.';
  }

  @override
  String questionProgress(int number, int total) {
    return 'Frage $number von $total';
  }

  @override
  String secondsLeft(int seconds) {
    return '$seconds s';
  }

  @override
  String get answerTrue => 'Wahr';

  @override
  String get answerFalse => 'Falsch';

  @override
  String feedbackCorrect(String variant) {
    String _temp0 = intl.Intl.selectLogic(variant, {
      'a': 'Richtig!',
      'b': 'Genau!',
      'other': 'Stimmt!',
    });
    return '$_temp0';
  }

  @override
  String feedbackWrong(String variant) {
    String _temp0 = intl.Intl.selectLogic(variant, {
      'a': 'Leider falsch',
      'b': 'Knapp daneben',
      'other': 'Nicht ganz',
    });
    return '$_temp0';
  }

  @override
  String opponentWasRight(String opponent) {
    return '$opponent lag richtig.';
  }

  @override
  String opponentWasWrong(String opponent) {
    return '$opponent lag falsch.';
  }

  @override
  String opponentTimedOut(String opponent) {
    return 'Bei $opponent ist die Zeit abgelaufen.';
  }

  @override
  String opponentAnswerLabel(String opponent) {
    return 'Antwort von $opponent';
  }

  @override
  String get feedbackTimeout => 'Zeit abgelaufen';

  @override
  String roundResultTitle(int round) {
    return 'Runde $round';
  }

  @override
  String opponentNotPlayedYet(String opponent) {
    return '$opponent hat diese Runde noch nicht gespielt.';
  }

  @override
  String opponentResult(String opponent) {
    return '$opponent:';
  }

  @override
  String get backToGames => 'Zur Spielübersicht';

  @override
  String get endReasonResignedByYou => 'Du hast aufgegeben.';

  @override
  String endReasonResignedByOpponent(String opponent) {
    return '$opponent hat aufgegeben.';
  }

  @override
  String get endReasonInactiveYou => 'Du hast 7 Tage lang nicht gespielt.';

  @override
  String endReasonInactiveOpponent(String opponent) {
    return '$opponent hat 7 Tage lang nicht gespielt.';
  }

  @override
  String get rematch => 'Revanche';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get languageTitle => 'Sprache';

  @override
  String get languageSystem => 'Gerätesprache';

  @override
  String get aboutTitle => 'Über diese App';

  @override
  String get aboutText =>
      'Noch eine Quiz-App, ja. Hier forderst du andere heraus, und ihr beantwortet abwechselnd dieselben Fragen aus verschiedenen Kategorien.';

  @override
  String get aboutCreditsTitle => 'Fragen';

  @override
  String get aboutCredits =>
      'Die Fragen stammen aus der Open Trivia Database (opentdb.com) und stehen unter der Lizenz Creative Commons Namensnennung – Weitergabe unter gleichen Bedingungen 4.0 International (CC BY-SA 4.0). Sie wurden ins Deutsche übersetzt.';

  @override
  String get aboutLicenseUrl =>
      'https://creativecommons.org/licenses/by-sa/4.0/deed.de';

  @override
  String aboutLoggedInAs(String nickname) {
    return 'Angemeldet als $nickname';
  }
}
