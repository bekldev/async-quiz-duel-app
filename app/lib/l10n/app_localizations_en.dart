// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Just Another Quiz App';

  @override
  String get retry => 'Try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get next => 'Next';

  @override
  String get errorNetwork =>
      'Can\'t reach the server. Please check your internet connection.';

  @override
  String get errorServer =>
      'The server reported an error. Please try again later.';

  @override
  String get errorRateLimited => 'Too many attempts. Please wait a while.';

  @override
  String get errorSessionExpired =>
      'Your session is no longer valid. Please choose a nickname again.';

  @override
  String get errorGameFinished => 'This game is already over.';

  @override
  String get errorNotEnoughQuestions =>
      'The server doesn\'t have enough questions.';

  @override
  String get nicknameTitle => 'What should others call you?';

  @override
  String get nicknameIntro =>
      'Other players can challenge you with this nickname. You don\'t need an account with email or password.';

  @override
  String get nicknameLabel => 'Nickname';

  @override
  String get nicknameHint => '3 to 16 characters: letters, digits, _ and -';

  @override
  String get nicknameSubmit => 'Let\'s go';

  @override
  String get nicknameInvalid =>
      'The nickname must be 3 to 16 characters long and may only contain letters, digits, _ and -.';

  @override
  String get nicknameTaken => 'This nickname is already taken.';

  @override
  String get gamesTitle => 'My games';

  @override
  String get sectionYourTurn => 'Your turn';

  @override
  String get sectionTheirTurn => 'Opponent\'s turn';

  @override
  String get sectionFinished => 'Finished';

  @override
  String get noGames => 'No games yet';

  @override
  String get noGamesHint =>
      'Challenge someone by nickname or get a random opponent.';

  @override
  String get newGame => 'New game';

  @override
  String get searchingOpponent => 'Looking for a random opponent …';

  @override
  String get stopSearching => 'Stop searching';

  @override
  String roundOf(int round, int total) {
    return 'Round $round of $total';
  }

  @override
  String roundLabel(int round) {
    return 'Round $round';
  }

  @override
  String score(int mine, int theirs) {
    return '$mine : $theirs';
  }

  @override
  String get resultWon => 'You won!';

  @override
  String get resultLost => 'You lost';

  @override
  String get resultDraw => 'Draw';

  @override
  String get newGameTitle => 'New game';

  @override
  String get randomOpponent => 'Random opponent';

  @override
  String get randomOpponentInfo =>
      'You\'ll be matched with the player who has been waiting longest.';

  @override
  String get queued =>
      'You\'re in the queue. As soon as an opponent is found, the game shows up in your list.';

  @override
  String get challengeByNickname => 'Opponent by nickname';

  @override
  String get opponentNicknameLabel => 'Opponent\'s nickname';

  @override
  String get challenge => 'Challenge';

  @override
  String get difficultyLabel => 'Question difficulty';

  @override
  String difficultyName(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      'easy': 'Easy',
      'medium': 'Medium',
      'hard': 'Hard',
      'other': 'Mixed',
    });
    return '$_temp0';
  }

  @override
  String get userNotFound => 'There is no player with this nickname.';

  @override
  String get cannotPlayYourself => 'You can\'t play against yourself.';

  @override
  String versus(String opponent) {
    return 'You vs. $opponent';
  }

  @override
  String get you => 'You';

  @override
  String get chooseCategory => 'Choose category';

  @override
  String get play => 'Play round';

  @override
  String waitingForOpponent(String opponent) {
    return 'It\'s $opponent\'s turn';
  }

  @override
  String get resign => 'Resign';

  @override
  String get resignConfirmTitle => 'Resign this game?';

  @override
  String get resignConfirmText => 'If you resign, your opponent wins the game.';

  @override
  String get categoryTitle => 'Choose a category';

  @override
  String categoryHint(String opponent) {
    return '$opponent gets the same three questions afterwards.';
  }

  @override
  String questionProgress(int number, int total) {
    return 'Question $number of $total';
  }

  @override
  String secondsLeft(int seconds) {
    return '$seconds s';
  }

  @override
  String get answerTrue => 'True';

  @override
  String get answerFalse => 'False';

  @override
  String feedbackCorrect(String variant) {
    String _temp0 = intl.Intl.selectLogic(variant, {
      'a': 'Correct!',
      'b': 'Right!',
      'other': 'Exactly!',
    });
    return '$_temp0';
  }

  @override
  String feedbackWrong(String variant) {
    String _temp0 = intl.Intl.selectLogic(variant, {
      'a': 'Wrong',
      'b': 'Close, but no',
      'other': 'Not quite',
    });
    return '$_temp0';
  }

  @override
  String opponentWasRight(String opponent) {
    return '$opponent got it right.';
  }

  @override
  String opponentWasWrong(String opponent) {
    return '$opponent got it wrong.';
  }

  @override
  String opponentTimedOut(String opponent) {
    return '$opponent ran out of time.';
  }

  @override
  String opponentAnswerLabel(String opponent) {
    return '$opponent\'s answer';
  }

  @override
  String get feedbackTimeout => 'Time\'s up';

  @override
  String roundResultTitle(int round) {
    return 'Round $round';
  }

  @override
  String opponentNotPlayedYet(String opponent) {
    return '$opponent hasn\'t played this round yet.';
  }

  @override
  String opponentResult(String opponent) {
    return '$opponent:';
  }

  @override
  String get backToGames => 'Back to games';

  @override
  String get endReasonResignedByYou => 'You resigned.';

  @override
  String endReasonResignedByOpponent(String opponent) {
    return '$opponent resigned.';
  }

  @override
  String get endReasonInactiveYou => 'You didn\'t play for 7 days.';

  @override
  String endReasonInactiveOpponent(String opponent) {
    return '$opponent didn\'t play for 7 days.';
  }

  @override
  String get rematch => 'Rematch';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageSystem => 'Device language';

  @override
  String get aboutTitle => 'About this app';

  @override
  String get aboutText =>
      'Yes, another quiz app. This one is for two: challenge others and take turns answering the same questions from different categories.';

  @override
  String get aboutCreditsTitle => 'Questions';

  @override
  String get aboutCredits =>
      'The questions come from the Open Trivia Database (opentdb.com) and are licensed under Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0).';

  @override
  String get aboutLicenseUrl =>
      'https://creativecommons.org/licenses/by-sa/4.0/';

  @override
  String aboutLoggedInAs(String nickname) {
    return 'Signed in as $nickname';
  }
}
