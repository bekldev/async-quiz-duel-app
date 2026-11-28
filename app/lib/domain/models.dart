/// Plain data classes mirroring the server's JSON responses.
library;

class User {
  const User({required this.id, required this.nickname});

  final int id;
  final String nickname;

  factory User.fromJson(Map<String, dynamic> json) =>
      User(id: json['id'] as int, nickname: json['nickname'] as String);
}

class Category {
  const Category({required this.key, required this.name});

  final String key;
  final String name;

  factory Category.fromJson(Map<String, dynamic> json) =>
      Category(key: json['key'] as String, name: json['name'] as String);
}

enum NextAction { chooseCategory, answer, wait, none }

enum GameResult { won, lost, draw }

enum EndReason { completed, resigned, inactive }

enum QuestionType { multiple, boolean }

/// Question difficulty of a game. [Difficulty.mixed] uses questions of all difficulties.
enum Difficulty { mixed, easy, medium, hard }

/// How the opponent answered a question, in the answer order shown to this user.
class OpponentAnswer {
  const OpponentAnswer({required this.choice, required this.correct});

  /// Index of the chosen answer, null if the opponent ran out of time.
  final int? choice;
  final bool correct;

  static OpponentAnswer? fromJson(Object? json) {
    if (json == null) return null;
    final map = json as Map<String, dynamic>;
    return OpponentAnswer(choice: map['choice'] as int?, correct: map['correct'] as bool);
  }
}

/// A game as seen by the current user. The game list returns the same shape without rounds.
class Game {
  const Game({
    required this.id,
    required this.isFinished,
    required this.endReason,
    required this.result,
    required this.opponent,
    required this.difficulty,
    required this.yourTurn,
    required this.nextAction,
    required this.categoryOptions,
    required this.currentRound,
    required this.totalRounds,
    required this.myScore,
    required this.opponentScore,
    required this.rounds,
  });

  final int id;
  final bool isFinished;
  final EndReason? endReason;
  final GameResult? result;
  final User opponent;
  final Difficulty difficulty;
  final bool yourTurn;
  final NextAction nextAction;
  final List<Category>? categoryOptions;
  final int currentRound;
  final int totalRounds;
  final int myScore;
  final int opponentScore;
  final List<Round> rounds;

  factory Game.fromJson(Map<String, dynamic> json) => Game(
        id: json['id'] as int,
        isFinished: json['status'] == 'finished',
        endReason: _enumOrNull(EndReason.values, json['endReason']),
        result: _enumOrNull(GameResult.values, json['result']),
        opponent: User.fromJson(json['opponent'] as Map<String, dynamic>),
        difficulty: _enumOrNull(Difficulty.values, json['difficulty']) ?? Difficulty.mixed,
        yourTurn: json['yourTurn'] as bool,
        nextAction: switch (json['nextAction']) {
          'choose_category' => NextAction.chooseCategory,
          'answer' => NextAction.answer,
          'wait' => NextAction.wait,
          _ => NextAction.none,
        },
        categoryOptions: (json['categoryOptions'] as List?)
            ?.map((c) => Category.fromJson(c as Map<String, dynamic>))
            .toList(),
        currentRound: json['currentRound'] as int,
        totalRounds: json['totalRounds'] as int,
        myScore: json['myScore'] as int,
        opponentScore: json['opponentScore'] as int,
        rounds: ((json['rounds'] as List?) ?? const [])
            .map((r) => Round.fromJson(r as Map<String, dynamic>))
            .toList(),
      );
}

class Round {
  const Round({
    required this.index,
    required this.category,
    required this.startedByMe,
    required this.myResults,
    required this.opponentResults,
    required this.questions,
  });

  final int index;
  final Category? category;
  final bool startedByMe;

  /// One entry per question: true = correct, false = wrong, null = not played (or hidden).
  final List<bool?> myResults;
  final List<bool?> opponentResults;

  /// Only the questions the user has already answered.
  final List<ReviewedQuestion> questions;

  bool get opponentPlayed => opponentResults.every((r) => r != null);

  factory Round.fromJson(Map<String, dynamic> json) => Round(
        index: json['index'] as int,
        category: json['category'] == null
            ? null
            : Category.fromJson(json['category'] as Map<String, dynamic>),
        startedByMe: json['startedByMe'] as bool,
        myResults: List<bool?>.from(json['myResults'] as List),
        opponentResults: List<bool?>.from(json['opponentResults'] as List),
        questions: (json['questions'] as List)
            .map((q) => ReviewedQuestion.fromJson(q as Map<String, dynamic>))
            .toList(),
      );
}

/// A question the user already answered, including the correct answer.
class ReviewedQuestion {
  const ReviewedQuestion({
    required this.position,
    required this.type,
    required this.text,
    required this.answers,
    required this.correctIndex,
    required this.myChoice,
    required this.correct,
    required this.opponent,
  });

  final int position;
  final QuestionType type;
  final String text;
  final List<String>? answers;
  final int correctIndex;
  final int? myChoice;
  final bool correct;

  /// Set once the opponent has answered this question too.
  final OpponentAnswer? opponent;

  factory ReviewedQuestion.fromJson(Map<String, dynamic> json) => ReviewedQuestion(
        position: json['position'] as int,
        type: QuestionType.values.byName(json['type'] as String),
        text: json['text'] as String,
        answers: (json['answers'] as List?)?.cast<String>(),
        correctIndex: json['correctIndex'] as int,
        myChoice: json['myChoice'] as int?,
        correct: json['correct'] as bool,
        opponent: OpponentAnswer.fromJson(json['opponent']),
      );
}

/// A question while it is being played. Never contains the correct answer.
class Question {
  const Question({
    required this.roundIndex,
    required this.position,
    required this.category,
    required this.type,
    required this.text,
    required this.answers,
    required this.timeLimit,
    required this.remaining,
    required this.opponent,
  });

  final int roundIndex;
  final int position;
  final Category category;
  final QuestionType type;
  final String text;

  /// Answer texts for multiple choice. Null for true/false, where the app shows localized labels.
  final List<String>? answers;
  final Duration timeLimit;
  final Duration remaining;
  final User opponent;

  factory Question.fromJson(Map<String, dynamic> json) => Question(
        roundIndex: json['roundIndex'] as int,
        position: json['position'] as int,
        category: Category.fromJson(json['category'] as Map<String, dynamic>),
        type: QuestionType.values.byName(json['type'] as String),
        text: json['text'] as String,
        answers: (json['answers'] as List?)?.cast<String>(),
        timeLimit: Duration(milliseconds: json['timeLimitMs'] as int),
        remaining: Duration(milliseconds: json['remainingMs'] as int),
        opponent: User.fromJson(json['opponent'] as Map<String, dynamic>),
      );
}

class AnswerResult {
  const AnswerResult({
    required this.correct,
    required this.timedOut,
    required this.choice,
    required this.correctIndex,
    required this.roundDone,
    required this.gameFinished,
    required this.opponent,
  });

  final bool correct;
  final bool timedOut;
  final int? choice;
  final int correctIndex;
  final bool roundDone;
  final bool gameFinished;

  /// Set if the opponent already answered this question.
  final OpponentAnswer? opponent;

  factory AnswerResult.fromJson(Map<String, dynamic> json) => AnswerResult(
        correct: json['correct'] as bool,
        timedOut: json['timedOut'] as bool,
        choice: json['choice'] as int?,
        correctIndex: json['correctIndex'] as int,
        roundDone: json['roundDone'] as bool,
        gameFinished: json['gameFinished'] as bool,
        opponent: OpponentAnswer.fromJson(json['opponent']),
      );
}

class GameList {
  const GameList({
    required this.yourTurn,
    required this.theirTurn,
    required this.finished,
    required this.searching,
  });

  final List<Game> yourTurn;
  final List<Game> theirTurn;
  final List<Game> finished;
  final bool searching;

  bool get isEmpty => yourTurn.isEmpty && theirTurn.isEmpty && finished.isEmpty && !searching;

  factory GameList.fromJson(Map<String, dynamic> json) {
    List<Game> games(String key) =>
        (json[key] as List).map((g) => Game.fromJson(g as Map<String, dynamic>)).toList();
    return GameList(
      yourTurn: games('yourTurn'),
      theirTurn: games('theirTurn'),
      finished: games('finished'),
      searching: json['searching'] as bool,
    );
  }
}

/// Result of joining random matchmaking: either a new game or a place in the queue.
class MatchResult {
  const MatchResult({this.game});

  final Game? game;

  bool get queued => game == null;
}

T? _enumOrNull<T extends Enum>(List<T> values, Object? name) =>
    name == null ? null : values.byName(name as String);
