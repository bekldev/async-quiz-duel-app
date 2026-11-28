import { beforeEach, describe, expect, it } from 'vitest';
import { openDb, type Db } from '../src/db/db.js';
import { ANSWER_TIME_MS, INACTIVITY_LIMIT_MS } from '../src/domain/rules.js';
import { GameService } from '../src/services/games.js';
import { joinQueue } from '../src/services/matchmaking.js';
import { importQuestions, type RawQuestion } from '../src/seed/seed.js';
import { createUser } from '../src/services/users.js';
import { onGameEvent, type GameEvent } from '../src/services/events.js';

/** 4 categories with 8 multiple choice and 2 true/false questions each. */
function fixtureQuestions(): RawQuestion[] {
  const questions: RawQuestion[] = [];
  for (const kategorie of ['History', 'Geography', 'Sports', 'Art']) {
    for (let i = 0; i < 10; i++) {
      const boolean = i >= 8;
      questions.push({
        id: `${kategorie}-${i}`,
        kategorie,
        schwierigkeit: i % 2 === 0 ? 'easy' : 'hard',
        typ: boolean ? 'boolean' : 'multiple',
        frage: `${kategorie} Frage ${i}`,
        richtige_antwort: boolean ? (i === 8 ? 'Wahr' : 'Falsch') : 'richtig',
        falsche_antworten: boolean ? [i === 8 ? 'Falsch' : 'Wahr'] : ['falsch 1', 'falsch 2', 'falsch 3'],
      });
    }
  }
  return questions;
}

let db: Db;
let now: number;
let games: GameService;
let alice: number;
let bob: number;

beforeEach(() => {
  db = openDb(':memory:');
  importQuestions(db, fixtureQuestions());
  now = 1_000_000;
  games = new GameService(db, () => now);
  alice = createUser(db, 'alice', now).user.id;
  bob = createUser(db, 'bob', now).user.id;
});

/** The displayed index of the correct answer for the open question, read directly from the database. */
function correctChoice(gameId: number, userId: number): number {
  const row = db
    .prepare(
      `SELECT a.option_order, q.type, q.correct_bool FROM answers a
       JOIN round_questions rq ON rq.game_id = a.game_id AND rq.round_index = a.round_index AND rq.position = a.position
       JOIN questions q ON q.id = rq.question_id
       WHERE a.game_id = ? AND a.user_id = ? AND a.answered_at IS NULL`,
    )
    .get(gameId, userId) as { option_order: string | null; type: string; correct_bool: number | null };
  if (row.type === 'boolean') return row.correct_bool ? 0 : 1;
  return (JSON.parse(row.option_order!) as number[]).indexOf(0);
}

/** Plays the user's three questions of the current round with the given correctness. */
function playRound(gameId: number, userId: number, results: boolean[]) {
  const game = games.getGame(gameId, userId, 'de');
  if (game.nextAction === 'choose_category') games.chooseCategory(gameId, userId, game.categoryOptions![0].key);
  for (const correct of results) {
    const q = games.serveQuestion(gameId, userId, 'de');
    const right = correctChoice(gameId, userId);
    const choice = correct ? right : (right + 1) % (q.type === 'boolean' ? 2 : 4);
    now += 1000;
    expect(games.answer(gameId, userId, choice).correct).toBe(correct);
  }
}

describe('game flow', () => {
  it('alternates the starting player and keeps the turn order', () => {
    const id = games.createGame(alice, bob);
    expect(games.getGame(id, alice, 'de').nextAction).toBe('choose_category');
    expect(games.getGame(id, bob, 'de').nextAction).toBe('wait');

    playRound(id, alice, [true, true, true]);
    expect(games.getGame(id, bob, 'de').nextAction).toBe('answer');
    expect(games.getGame(id, alice, 'de').yourTurn).toBe(false);

    playRound(id, bob, [true, true, true]);
    // Bob starts round 2, so the turn stays with him and he picks the category.
    const forBob = games.getGame(id, bob, 'de');
    expect(forBob.currentRound).toBe(1);
    expect(forBob.nextAction).toBe('choose_category');
    expect(forBob.rounds[1].startedByMe).toBe(true);
  });

  it('gives both players the same questions and never repeats a question', () => {
    const id = games.createGame(alice, bob);
    for (let r = 0; r < 6; r++) {
      const [first, second] = r % 2 === 0 ? [alice, bob] : [bob, alice];
      playRound(id, first, [true, false, true]);
      playRound(id, second, [false, true, true]);
    }
    const served = db.prepare('SELECT question_id FROM round_questions WHERE game_id = ?').all(id);
    expect(served).toHaveLength(18);
    const aliceView = games.getGame(id, alice, 'de');
    const bobView = games.getGame(id, bob, 'de');
    expect(aliceView.rounds.map((r) => r.questions.map((q) => q.text))).toEqual(
      bobView.rounds.map((r) => r.questions.map((q) => q.text)),
    );
    for (const round of aliceView.rounds) {
      expect(round.questions.filter((q) => q.type === 'boolean').length).toBeLessThanOrEqual(1);
    }
  });

  it('decides the winner by total correct answers', () => {
    const id = games.createGame(alice, bob);
    for (let r = 0; r < 6; r++) {
      const [first, second] = r % 2 === 0 ? [alice, bob] : [bob, alice];
      playRound(id, first, first === alice ? [true, true, true] : [true, false, false]);
      playRound(id, second, second === alice ? [true, true, true] : [true, false, false]);
    }
    const game = games.getGame(id, alice, 'de');
    expect(game.status).toBe('finished');
    expect(game.endReason).toBe('completed');
    expect(game.result).toBe('won');
    expect(game.myScore).toBe(18);
    expect(game.opponentScore).toBe(6);
    expect(games.getGame(id, bob, 'de').result).toBe('lost');
  });

  it('ends in a draw on equal scores', () => {
    const id = games.createGame(alice, bob);
    for (let r = 0; r < 6; r++) {
      const [first, second] = r % 2 === 0 ? [alice, bob] : [bob, alice];
      playRound(id, first, [true, false, true]);
      playRound(id, second, [false, true, true]);
    }
    const game = games.getGame(id, alice, 'de');
    expect(game.result).toBe('draw');
    expect(game.myScore).toBe(12);
    expect(game.opponentScore).toBe(12);
  });
});

describe('information hiding', () => {
  it('never sends the correct answer before the question is answered', () => {
    const id = games.createGame(alice, bob);
    const game = games.getGame(id, alice, 'de');
    games.chooseCategory(id, alice, game.categoryOptions![0].key);
    const question = games.serveQuestion(id, alice, 'de');
    expect(JSON.stringify(question)).not.toMatch(/correct/i);
    expect(games.getGame(id, alice, 'de').rounds[0].questions).toHaveLength(0);
  });

  it('hides the opponent results of a round until the user played it', () => {
    const id = games.createGame(alice, bob);
    playRound(id, alice, [true, true, true]);
    const forBob = games.getGame(id, bob, 'de');
    expect(forBob.rounds[0].opponentResults).toEqual([null, null, null]);
    expect(forBob.opponentScore).toBe(0);
    playRound(id, bob, [false, false, false]);
    expect(games.getGame(id, bob, 'de').rounds[0].opponentResults).toEqual([true, true, true]);
  });
});

describe('timeouts', () => {
  it('counts a late answer as wrong', () => {
    const id = games.createGame(alice, bob);
    games.chooseCategory(id, alice, games.getGame(id, alice, 'de').categoryOptions![0].key);
    games.serveQuestion(id, alice, 'de');
    const right = correctChoice(id, alice);
    now += ANSWER_TIME_MS + 5000;
    const result = games.answer(id, alice, right);
    expect(result).toMatchObject({ correct: false, timedOut: true, choice: null });
  });

  it('counts an abandoned question as wrong when the next one is requested', () => {
    const id = games.createGame(alice, bob);
    games.chooseCategory(id, alice, games.getGame(id, alice, 'de').categoryOptions![0].key);
    const first = games.serveQuestion(id, alice, 'de');
    now += ANSWER_TIME_MS + 5000;
    const second = games.serveQuestion(id, alice, 'de');
    expect(second.position).toBe(first.position + 1);
    expect(games.getGame(id, alice, 'de').rounds[0].myResults).toEqual([false, null, null]);
  });

  it('returns the same question with less time when requested twice', () => {
    const id = games.createGame(alice, bob);
    games.chooseCategory(id, alice, games.getGame(id, alice, 'de').categoryOptions![0].key);
    const first = games.serveQuestion(id, alice, 'de');
    now += 5000;
    const again = games.serveQuestion(id, alice, 'de');
    expect(again.text).toBe(first.text);
    expect(again.answers).toEqual(first.answers);
    expect(again.remainingMs).toBe(ANSWER_TIME_MS - 5000);
  });

  it('the player on turn loses after 7 days without a move', () => {
    const id = games.createGame(alice, bob);
    playRound(id, alice, [true, true, true]);
    now += INACTIVITY_LIMIT_MS + 1;
    games.expireStaleGames();
    const game = games.getGame(id, alice, 'de');
    expect(game.status).toBe('finished');
    expect(game.endReason).toBe('inactive');
    expect(game.result).toBe('won');
  });
});

describe('resign', () => {
  it('ends the game and the opponent wins', () => {
    const id = games.createGame(alice, bob);
    games.resign(id, bob);
    expect(games.getGame(id, alice, 'de')).toMatchObject({ status: 'finished', result: 'won', endReason: 'resigned' });
    expect(games.getGame(id, bob, 'de').result).toBe('lost');
    expect(() => games.serveQuestion(id, alice, 'de')).toThrow('game_finished');
  });

  it('allows a rematch after the game ended', () => {
    const id = games.createGame(alice, bob);
    games.resign(id, alice);
    const rematch = games.rematch(id, bob);
    expect(games.getGame(rematch, bob, 'de').nextAction).toBe('choose_category');
  });
});

describe('difficulty', () => {
  it('only uses questions of the chosen difficulty', () => {
    const id = games.createGame(alice, bob, 'easy');
    expect(games.getGame(id, alice, 'de').difficulty).toBe('easy');
    playRound(id, alice, [true, true, true]);
    const levels = db
      .prepare(
        `SELECT q.difficulty FROM round_questions rq JOIN questions q ON q.id = rq.question_id WHERE rq.game_id = ?`,
      )
      .all(id) as { difficulty: string }[];
    expect(levels.map((l) => l.difficulty)).toEqual(['easy', 'easy', 'easy']);
  });

  it('keeps the difficulty for a rematch', () => {
    const id = games.createGame(alice, bob, 'hard');
    games.resign(id, bob);
    expect(games.getGame(games.rematch(id, bob), bob, 'de').difficulty).toBe('hard');
  });

  it('matches only searchers with the same difficulty', () => {
    const carol = createUser(db, 'carol', now).user.id;
    expect(joinQueue(db, games, alice, now, 'easy')).toEqual({ status: 'queued' });
    expect(joinQueue(db, games, bob, now, 'hard')).toEqual({ status: 'queued' });
    const match = joinQueue(db, games, carol, now, 'easy');
    expect(match.status).toBe('matched');
    if (match.status === 'matched') expect(games.getGame(match.gameId, carol, 'de').opponent.id).toBe(alice);
  });
});

describe("opponent's answers", () => {
  /** The stored answer (0 = correct) behind a displayed choice of a player. */
  function storedAnswer(gameId: number, userId: number, position: number, choice: number): number {
    const row = db
      .prepare('SELECT option_order FROM answers WHERE game_id = ? AND user_id = ? AND round_index = 0 AND position = ?')
      .get(gameId, userId, position) as { option_order: string | null };
    return row.option_order ? (JSON.parse(row.option_order) as number[])[choice] : choice;
  }

  it("shows the opponent's choice in the answer order of the viewer", () => {
    const id = games.createGame(alice, bob);
    games.chooseCategory(id, alice, games.getGame(id, alice, 'de').categoryOptions![0].key);
    const aliceChoices: number[] = [];
    for (let i = 0; i < 3; i++) {
      const q = games.serveQuestion(id, alice, 'de');
      const choice = q.type === 'boolean' ? 1 : 2;
      aliceChoices.push(choice);
      expect(games.answer(id, alice, choice).opponent).toBeNull(); // bob has not played yet
    }
    for (let i = 0; i < 3; i++) {
      const q = games.serveQuestion(id, bob, 'de');
      expect(q.opponent.nickname).toBe('alice');
      const result = games.answer(id, bob, 0);
      expect(result.opponent).not.toBeNull();
      expect(storedAnswer(id, bob, i, result.opponent!.choice!)).toBe(storedAnswer(id, alice, i, aliceChoices[i]));
      const review = games.getGame(id, bob, 'de').rounds[0].questions[i];
      expect(review.opponent).toEqual(result.opponent);
    }
  });

  it("reveals the opponent's result question by question", () => {
    const id = games.createGame(alice, bob);
    playRound(id, alice, [true, false, true]);
    games.serveQuestion(id, bob, 'de');
    games.answer(id, bob, 0);
    expect(games.getGame(id, bob, 'de').rounds[0].opponentResults).toEqual([true, null, null]);
  });
});

describe('matchmaking and events', () => {
  it('pairs with the longest waiting searcher', () => {
    const carol = createUser(db, 'carol', now).user.id;
    expect(joinQueue(db, games, alice, now)).toEqual({ status: 'queued' });
    now += 1;
    expect(joinQueue(db, games, bob, now)).toMatchObject({ status: 'matched' });
    expect(joinQueue(db, games, carol, now)).toEqual({ status: 'queued' });
  });

  it('announces turn changes and the game end', () => {
    const events: GameEvent[] = [];
    const off = onGameEvent((e) => events.push(e));
    const id = games.createGame(alice, bob);
    playRound(id, alice, [true, true, true]);
    games.resign(id, bob);
    off();
    expect(events.map((e) => e.type)).toEqual(['game_created', 'turn_changed', 'game_finished']);
  });
});

describe('translations', () => {
  it('serves English texts and falls back to German where a translation is missing', () => {
    const english = fixtureQuestions()
      .filter((q) => q.kategorie === 'History')
      .map((q) => ({ ...q, frage: `History question ${q.id}`, richtige_antwort: 'right', falsche_antworten: ['w1', 'w2', 'w3'] }));
    expect(importQuestions(db, english, 'en')).toEqual({ imported: 10, skipped: 0 });

    const id = games.createGame(alice, bob);
    const options = games.getGame(id, alice, 'en').categoryOptions!;
    const history = options.find((c) => c.key === 'history');
    const other = options.find((c) => c.key !== 'history')!;
    expect(other.name).toMatch(/^(Geography|Sports|Art)$/);

    games.chooseCategory(id, alice, (history ?? other).key);
    const question = games.serveQuestion(id, alice, 'en');
    expect(question.text).toMatch(history ? /^History question/ : / Frage /);
    expect(games.serveQuestion(id, alice, 'de').text).toMatch(/ Frage /);
  });
});

