import type { Db } from '../db/db.js';
import {
  ANSWER_TIME_MS,
  CATEGORY_CHOICES,
  QUESTIONS_PER_ROUND,
  ROUNDS_PER_GAME,
  type Difficulty,
  type Outcome,
  type QuestionType,
  type RoundProgress,
  answerCount,
  canFillRound,
  correctChoiceIndex,
  decideWinner,
  inactivityOutcome,
  isCorrectChoice,
  isInactive,
  isTimedOut,
  otherPlayer,
  phaseOf,
  pickRoundQuestions,
  resignOutcome,
  shuffle,
  starterOf,
  translateChoice,
  INACTIVITY_LIMIT_MS,
} from '../domain/rules.js';
import { ApiError } from './errors.js';
import { emitGameEvent } from './events.js';
import { userById } from './users.js';

type EndReason = 'completed' | 'resigned' | 'inactive';

interface GameRow {
  id: number;
  player1_id: number;
  player2_id: number;
  status: 'active' | 'finished';
  current_round: number;
  turn_user_id: number | null;
  winner_id: number | null;
  end_reason: EndReason | null;
  difficulty: Difficulty;
  created_at: number;
  last_move_at: number;
}

interface RoundRow {
  game_id: number;
  round_index: number;
  starter_id: number;
  category_options: string;
  category_id: number | null;
}

interface AnswerRow {
  round_index: number;
  position: number;
  user_id: number;
  option_order: string | null;
  served_at: number;
  answered_at: number | null;
  choice: number | null;
  correct: number;
}

interface QuestionRow {
  id: number;
  type: QuestionType;
  correct_bool: number | null;
  text: string;
  correct_answer: string | null;
  wrong_answers: string | null;
}

export interface CategoryView {
  key: string;
  name: string;
}

export interface QuestionView {
  roundIndex: number;
  position: number;
  category: CategoryView;
  type: QuestionType;
  text: string;
  /** Answer texts for multiple choice, null for true/false (the app shows localized labels). */
  answers: string[] | null;
  timeLimitMs: number;
  remainingMs: number;
  opponent: { id: number; nickname: string };
}

/** How the opponent answered a question, in the answer order shown to the viewer. */
export interface OpponentAnswer {
  choice: number | null;
  correct: boolean;
}

export interface AnswerResult {
  correct: boolean;
  timedOut: boolean;
  choice: number | null;
  correctIndex: number;
  roundDone: boolean;
  gameFinished: boolean;
  /** Set if the opponent already answered this question. */
  opponent: OpponentAnswer | null;
}

export type Clock = () => number;

export class GameService {
  constructor(
    private readonly db: Db,
    private readonly now: Clock = Date.now,
    private readonly random: () => number = Math.random,
  ) {}

  // ---------------------------------------------------------------- commands

  createGame(player1: number, player2: number, difficulty: Difficulty = 'mixed'): number {
    if (player1 === player2) throw new ApiError(400, 'cannot_play_yourself');
    return this.db.transaction(() => {
      const now = this.now();
      const id = Number(
        this.db
          .prepare(
            `INSERT INTO games (player1_id, player2_id, status, current_round, turn_user_id, difficulty, created_at, last_move_at)
             VALUES (?, ?, 'active', 0, ?, ?, ?, ?)`,
          )
          .run(player1, player2, player1, difficulty, now, now).lastInsertRowid,
      );
      if (!this.createRound(id, 0, player1, difficulty)) throw new ApiError(503, 'not_enough_questions');
      emitGameEvent({ type: 'game_created', gameId: id, userIds: [player1, player2], actorId: player1 });
      return id;
    })();
  }

  chooseCategory(gameId: number, userId: number, categoryKey: string): void {
    this.db.transaction(() => {
      const game = this.activeGameFor(gameId, userId);
      const round = this.round(gameId, game.current_round);
      const phase = phaseOf(this.progress(round), game.player1_id, game.player2_id);
      if (phase.kind !== 'choose_category' || phase.userId !== userId) throw new ApiError(409, 'not_your_turn');

      const category = this.db.prepare('SELECT id FROM categories WHERE key = ?').get(categoryKey) as
        | { id: number }
        | undefined;
      const options = JSON.parse(round.category_options) as number[];
      if (!category || !options.includes(category.id)) throw new ApiError(400, 'invalid_category');

      const candidates = this.db
        .prepare(
          `SELECT id, type FROM questions
           WHERE category_id = ? AND (? = 'mixed' OR difficulty = ?)
             AND id NOT IN (SELECT question_id FROM round_questions WHERE game_id = ?)`,
        )
        .all(category.id, game.difficulty, game.difficulty, gameId) as { id: number; type: QuestionType }[];
      const picked = pickRoundQuestions(candidates, this.random);
      if (!picked) throw new ApiError(409, 'category_exhausted');

      const insert = this.db.prepare(
        'INSERT INTO round_questions (game_id, round_index, position, question_id) VALUES (?, ?, ?, ?)',
      );
      picked.forEach((q, position) => insert.run(gameId, round.round_index, position, q.id));
      this.db
        .prepare('UPDATE rounds SET category_id = ? WHERE game_id = ? AND round_index = ?')
        .run(category.id, gameId, round.round_index);
      this.advance(gameId, this.now(), userId);
    })();
  }

  /**
   * Starts the timer for the next question of the user and returns it without the correct answer.
   * Calling it again while the timer runs returns the same question with the remaining time.
   */
  serveQuestion(gameId: number, userId: number, locale: string): QuestionView {
    return this.db.transaction(() => {
      this.closeExpiredQuestion(gameId, userId);
      const game = this.activeGameFor(gameId, userId);
      const opponent = userById(this.db, otherPlayer(userId, game.player1_id, game.player2_id))!;
      const round = this.round(gameId, game.current_round);
      const phase = phaseOf(this.progress(round), game.player1_id, game.player2_id);
      if (phase.kind !== 'answer' || phase.userId !== userId) throw new ApiError(409, 'no_question');

      const now = this.now();
      let answer = this.openAnswer(gameId, userId);
      if (!answer) {
        const position = (
          this.db
            .prepare('SELECT COUNT(*) AS n FROM answers WHERE game_id = ? AND round_index = ? AND user_id = ?')
            .get(gameId, round.round_index, userId) as { n: number }
        ).n;
        const question = this.questionAt(gameId, round.round_index, position, locale);
        const optionOrder = question.type === 'multiple' ? shuffle([0, 1, 2, 3], this.random) : null;
        this.db
          .prepare(
            `INSERT INTO answers (game_id, round_index, position, user_id, option_order, served_at)
             VALUES (?, ?, ?, ?, ?, ?)`,
          )
          .run(gameId, round.round_index, position, userId, optionOrder && JSON.stringify(optionOrder), now);
        answer = this.openAnswer(gameId, userId)!;
      }

      const question = this.questionAt(gameId, answer.round_index, answer.position, locale);
      return {
        roundIndex: answer.round_index,
        position: answer.position,
        category: this.categoryView(round.category_id!, locale),
        type: question.type,
        text: question.text,
        answers: answerTexts(question, answer.option_order),
        timeLimitMs: ANSWER_TIME_MS,
        remainingMs: Math.max(0, answer.served_at + ANSWER_TIME_MS - now),
        opponent,
      };
    })();
  }

  /** Grades the open question of the user. A null choice means the client timer ran out. */
  answer(gameId: number, userId: number, choice: number | null): AnswerResult {
    return this.db.transaction(() => {
      const active = this.activeGameFor(gameId, userId);
      const answer = this.openAnswer(gameId, userId);
      if (!answer) throw new ApiError(409, 'no_open_question');
      const question = this.questionAt(gameId, answer.round_index, answer.position, null);
      if (choice !== null && (!Number.isInteger(choice) || choice < 0 || choice >= answerCount(question.type))) {
        throw new ApiError(400, 'invalid_choice');
      }

      const now = this.now();
      const timedOut = isTimedOut(answer.served_at, now);
      const result = this.recordAnswer(gameId, answer, question, timedOut ? null : choice, now);
      const game = this.advance(gameId, now, userId);
      const theirs = this.db
        .prepare(
          `SELECT * FROM answers
           WHERE game_id = ? AND round_index = ? AND position = ? AND user_id = ? AND answered_at IS NOT NULL`,
        )
        .get(gameId, answer.round_index, answer.position, otherPlayer(userId, active.player1_id, active.player2_id)) as
        | AnswerRow
        | undefined;
      return {
        ...result,
        timedOut: timedOut || choice === null,
        roundDone: answer.position === QUESTIONS_PER_ROUND - 1,
        gameFinished: game.status === 'finished',
        opponent: theirs ? opponentAnswer(question.type, theirs, answer) : null,
      };
    })();
  }

  resign(gameId: number, userId: number): void {
    this.db.transaction(() => {
      const game = this.activeGameFor(gameId, userId);
      this.finish(game, resignOutcome(userId, game.player1_id, game.player2_id), 'resigned', userId);
    })();
  }

  /** Ends all games where the player on turn did not move for too long. */
  expireStaleGames(): number {
    return this.db.transaction(() => {
      const games = this.db
        .prepare("SELECT * FROM games WHERE status = 'active' AND last_move_at < ?")
        .all(this.now() - INACTIVITY_LIMIT_MS) as GameRow[];
      for (const game of games) {
        if (!isInactive(game.last_move_at, this.now()) || game.turn_user_id === null) continue;
        this.finish(game, inactivityOutcome(game.turn_user_id, game.player1_id, game.player2_id), 'inactive', null);
      }
      return games.length;
    })();
  }

  rematch(gameId: number, userId: number): number {
    const game = this.gameFor(gameId, userId);
    if (game.status !== 'finished') throw new ApiError(409, 'game_not_finished');
    return this.createGame(userId, otherPlayer(userId, game.player1_id, game.player2_id), game.difficulty);
  }

  // ---------------------------------------------------------------- queries

  getGame(gameId: number, userId: number, locale: string) {
    const game = this.gameFor(gameId, userId);
    const opponentId = otherPlayer(userId, game.player1_id, game.player2_id);
    const rounds = this.db
      .prepare('SELECT * FROM rounds WHERE game_id = ? ORDER BY round_index')
      .all(gameId) as RoundRow[];
    const answers = this.db
      .prepare('SELECT * FROM answers WHERE game_id = ? ORDER BY round_index, position')
      .all(gameId) as AnswerRow[];
    const finished = game.status === 'finished';

    let myScore = 0;
    let opponentScore = 0;
    const roundViews = rounds.map((round) => {
      const mine = answers.filter((a) => a.round_index === round.round_index && a.user_id === userId);
      const theirs = answers.filter((a) => a.round_index === round.round_index && a.user_id === opponentId);
      // The opponent's result for a question is only shown once the user answered it, so nothing is spoiled.
      const answeredByMe = (position: number) =>
        mine.some((a) => a.position === position && a.answered_at !== null);
      const visibleTheirs = theirs.filter((a) => finished || answeredByMe(a.position));
      myScore += mine.filter((a) => a.correct).length;
      opponentScore += visibleTheirs.filter((a) => a.correct).length;

      return {
        index: round.round_index,
        category: round.category_id === null ? null : this.categoryView(round.category_id, locale),
        startedByMe: round.starter_id === userId,
        myResults: resultsOf(mine),
        opponentResults: resultsOf(visibleTheirs),
        // Question content only for questions this user has already answered.
        questions: mine
          .filter((a) => a.answered_at !== null)
          .map((a) => {
            const q = this.questionAt(gameId, a.round_index, a.position, locale);
            const other = theirs.find((t) => t.position === a.position && t.answered_at !== null);
            return {
              position: a.position,
              type: q.type,
              text: q.text,
              answers: answerTexts(q, a.option_order),
              correctIndex: correctChoiceIndex(q.type, parseOrder(a.option_order), boolOf(q.correct_bool)),
              myChoice: a.choice,
              correct: a.correct === 1,
              opponent: other ? opponentAnswer(q.type, other, a) : null,
            };
          }),
      };
    });

    let nextAction: 'choose_category' | 'answer' | 'wait' | 'none' = 'none';
    let categoryOptions: CategoryView[] | null = null;
    if (!finished) {
      const round = rounds[game.current_round];
      const phase = phaseOf(this.progress(round), game.player1_id, game.player2_id);
      nextAction = 'wait';
      if (phase.kind === 'choose_category' && phase.userId === userId) {
        nextAction = 'choose_category';
        categoryOptions = (JSON.parse(round.category_options) as number[]).map((id) => this.categoryView(id, locale));
      } else if (phase.kind === 'answer' && phase.userId === userId) {
        nextAction = 'answer';
      }
    }

    return {
      id: game.id,
      status: game.status,
      endReason: game.end_reason,
      result: finished ? (game.winner_id === null ? 'draw' : game.winner_id === userId ? 'won' : 'lost') : null,
      opponent: userById(this.db, opponentId)!,
      difficulty: game.difficulty,
      yourTurn: game.turn_user_id === userId,
      nextAction,
      categoryOptions,
      currentRound: game.current_round,
      totalRounds: ROUNDS_PER_GAME,
      myScore,
      opponentScore,
      rounds: roundViews,
      createdAt: game.created_at,
      lastMoveAt: game.last_move_at,
    };
  }

  listGames(userId: number, locale: string) {
    const ids = this.db
      .prepare(
        `SELECT id, status FROM games WHERE player1_id = ? OR player2_id = ?
         ORDER BY last_move_at DESC`,
      )
      .all(userId, userId) as { id: number; status: string }[];
    const active = ids.filter((g) => g.status === 'active');
    const finished = ids.filter((g) => g.status === 'finished').slice(0, 30);
    const summaries = [...active, ...finished].map((g) => {
      const { rounds, categoryOptions, ...summary } = this.getGame(g.id, userId, locale);
      return summary;
    });
    return {
      yourTurn: summaries.filter((g) => g.status === 'active' && g.yourTurn),
      theirTurn: summaries.filter((g) => g.status === 'active' && !g.yourTurn),
      finished: summaries.filter((g) => g.status === 'finished'),
    };
  }

  // ---------------------------------------------------------------- state transitions

  /**
   * The one place where the game moves forward: completes rounds, opens the next round,
   * finishes the game and updates whose turn it is.
   */
  private advance(gameId: number, now: number, actorId: number): GameRow {
    let game = this.loadGame(gameId);
    const previousTurn = game.turn_user_id;
    for (;;) {
      const round = this.round(gameId, game.current_round);
      const phase = phaseOf(this.progress(round), game.player1_id, game.player2_id);
      if (phase.kind !== 'round_complete') {
        this.db
          .prepare('UPDATE games SET turn_user_id = ?, last_move_at = ? WHERE id = ?')
          .run(phase.userId, now, gameId);
        if (phase.userId !== previousTurn) emitGameEvent({ type: 'turn_changed', gameId, userId: phase.userId });
        return this.loadGame(gameId);
      }
      const next = game.current_round + 1;
      const opened =
        next < ROUNDS_PER_GAME &&
        this.createRound(gameId, next, starterOf(next, game.player1_id, game.player2_id), game.difficulty);
      if (!opened) {
        // Last round played (or no questions left): highest score wins.
        this.db.prepare('UPDATE games SET last_move_at = ? WHERE id = ?').run(now, gameId);
        this.finish(game, decideWinner(this.scores(gameId), game.player1_id, game.player2_id), 'completed', actorId);
        return this.loadGame(gameId);
      }
      this.db.prepare('UPDATE games SET current_round = ? WHERE id = ?').run(next, gameId);
      game = this.loadGame(gameId);
    }
  }

  private finish(game: GameRow, outcome: Outcome, reason: EndReason, actorId: number | null): void {
    this.db
      .prepare(
        `UPDATE games SET status = 'finished', winner_id = ?, end_reason = ?, turn_user_id = NULL WHERE id = ?`,
      )
      .run(outcome.winnerId, reason, game.id);
    emitGameEvent({
      type: 'game_finished',
      gameId: game.id,
      userIds: [game.player1_id, game.player2_id],
      winnerId: outcome.winnerId,
      reason,
      actorId,
    });
  }

  /** Opens a round with random category options. Returns false if no category has enough questions left. */
  private createRound(gameId: number, roundIndex: number, starterId: number, difficulty: Difficulty): boolean {
    const stats = this.db
      .prepare(
        `SELECT category_id AS id,
                SUM(type = 'multiple') AS multiple,
                SUM(type = 'boolean') AS boolean
         FROM questions
         WHERE (? = 'mixed' OR difficulty = ?)
           AND id NOT IN (SELECT question_id FROM round_questions WHERE game_id = ?)
         GROUP BY category_id`,
      )
      .all(difficulty, difficulty, gameId) as { id: number; multiple: number; boolean: number }[];
    const eligible = stats.filter((c) => canFillRound(c.multiple, c.boolean)).map((c) => c.id);
    if (eligible.length === 0) return false;
    const options = shuffle(eligible, this.random).slice(0, CATEGORY_CHOICES);
    this.db
      .prepare('INSERT INTO rounds (game_id, round_index, starter_id, category_options) VALUES (?, ?, ?, ?)')
      .run(gameId, roundIndex, starterId, JSON.stringify(options));
    return true;
  }

  /** If the timer of an open question ran out without an answer, it is recorded as wrong. */
  private closeExpiredQuestion(gameId: number, userId: number): void {
    const answer = this.openAnswer(gameId, userId);
    const now = this.now();
    if (!answer || !isTimedOut(answer.served_at, now)) return;
    const question = this.questionAt(gameId, answer.round_index, answer.position, null);
    this.recordAnswer(gameId, answer, question, null, answer.served_at + ANSWER_TIME_MS);
    this.advance(gameId, now, userId);
  }

  private recordAnswer(gameId: number, answer: AnswerRow, question: QuestionRow, choice: number | null, at: number) {
    const order = parseOrder(answer.option_order);
    const correctBool = boolOf(question.correct_bool);
    const correct = isCorrectChoice(question.type, choice, order, correctBool);
    this.db
      .prepare(
        `UPDATE answers SET answered_at = ?, choice = ?, correct = ?
         WHERE game_id = ? AND round_index = ? AND position = ? AND user_id = ?`,
      )
      .run(at, choice, correct ? 1 : 0, gameId, answer.round_index, answer.position, answer.user_id);
    return { correct, choice, correctIndex: correctChoiceIndex(question.type, order, correctBool) };
  }

  // ---------------------------------------------------------------- helpers

  private loadGame(gameId: number): GameRow {
    const game = this.db.prepare('SELECT * FROM games WHERE id = ?').get(gameId) as GameRow | undefined;
    if (!game) throw new ApiError(404, 'game_not_found');
    return game;
  }

  private gameFor(gameId: number, userId: number): GameRow {
    const game = this.loadGame(gameId);
    if (game.player1_id !== userId && game.player2_id !== userId) throw new ApiError(404, 'game_not_found');
    return game;
  }

  private activeGameFor(gameId: number, userId: number): GameRow {
    const game = this.gameFor(gameId, userId);
    if (game.status !== 'active') throw new ApiError(409, 'game_finished');
    return game;
  }

  private round(gameId: number, roundIndex: number): RoundRow {
    return this.db
      .prepare('SELECT * FROM rounds WHERE game_id = ? AND round_index = ?')
      .get(gameId, roundIndex) as RoundRow;
  }

  private progress(round: RoundRow): RoundProgress {
    const rows = this.db
      .prepare(
        `SELECT user_id, COUNT(*) AS n FROM answers
         WHERE game_id = ? AND round_index = ? AND answered_at IS NOT NULL GROUP BY user_id`,
      )
      .all(round.game_id, round.round_index) as { user_id: number; n: number }[];
    return {
      index: round.round_index,
      starterId: round.starter_id,
      categoryChosen: round.category_id !== null,
      answered: new Map(rows.map((r) => [r.user_id, r.n])),
    };
  }

  private scores(gameId: number): Map<number, number> {
    const rows = this.db
      .prepare('SELECT user_id, SUM(correct) AS score FROM answers WHERE game_id = ? GROUP BY user_id')
      .all(gameId) as { user_id: number; score: number }[];
    return new Map(rows.map((r) => [r.user_id, r.score]));
  }

  private openAnswer(gameId: number, userId: number): AnswerRow | undefined {
    return this.db
      .prepare('SELECT * FROM answers WHERE game_id = ? AND user_id = ? AND answered_at IS NULL')
      .get(gameId, userId) as AnswerRow | undefined;
  }

  /** Loads a question of the game in the given locale, falling back to the default locale. */
  private questionAt(gameId: number, roundIndex: number, position: number, locale: string | null): QuestionRow {
    const row = this.db
      .prepare(
        `SELECT q.id, q.type, q.correct_bool, t.text, t.correct_answer, t.wrong_answers
         FROM round_questions rq
         JOIN questions q ON q.id = rq.question_id
         JOIN question_translations t ON t.question_id = q.id
         WHERE rq.game_id = ? AND rq.round_index = ? AND rq.position = ? AND t.locale IN (?, 'de')
         ORDER BY t.locale = ? DESC LIMIT 1`,
      )
      .get(gameId, roundIndex, position, locale ?? 'de', locale ?? 'de') as QuestionRow | undefined;
    if (!row) throw new ApiError(500, 'question_missing');
    return row;
  }

  private categoryView(categoryId: number, locale: string): CategoryView {
    const row = this.db
      .prepare(
        `SELECT c.key, t.name FROM categories c
         LEFT JOIN category_translations t ON t.category_id = c.id AND t.locale IN (?, 'de')
         WHERE c.id = ? ORDER BY t.locale = ? DESC LIMIT 1`,
      )
      .get(locale, categoryId, locale) as { key: string; name: string | null };
    return { key: row.key, name: row.name ?? row.key };
  }
}

function resultsOf(answers: AnswerRow[]): (boolean | null)[] {
  const results: (boolean | null)[] = [null, null, null];
  for (const a of answers) if (a.answered_at !== null) results[a.position] = a.correct === 1;
  return results;
}

/** The opponent's answer translated into the answer order the viewer saw. */
function opponentAnswer(type: QuestionType, theirs: AnswerRow, mine: AnswerRow): OpponentAnswer {
  return {
    choice: translateChoice(type, theirs.choice, parseOrder(theirs.option_order), parseOrder(mine.option_order)),
    correct: theirs.correct === 1,
  };
}

function parseOrder(raw: string | null): number[] | null {
  return raw === null ? null : (JSON.parse(raw) as number[]);
}

function boolOf(value: number | null): boolean | null {
  return value === null ? null : value === 1;
}

/** Answer texts in the order they were shown to the player. */
function answerTexts(question: QuestionRow, rawOrder: string | null): string[] | null {
  if (question.type === 'boolean') return null;
  const stored = [question.correct_answer!, ...(JSON.parse(question.wrong_answers!) as string[])];
  return parseOrder(rawOrder)!.map((i) => stored[i]);
}
