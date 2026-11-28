import Database from 'better-sqlite3';
import { beforeEach, describe, expect, it } from 'vitest';
import { migrate, openDb, SCHEMA, type Db } from '../src/db/db.js';
import type { PushMessage, PushSender, SendResult } from '../src/push/fcm.js';
import { startPushNotifications } from '../src/push/notifier.js';
import { GameService } from '../src/services/games.js';
import { saveToken, tokensOf } from '../src/services/push-tokens.js';
import { createUser } from '../src/services/users.js';
import { importQuestions } from '../src/seed/seed.js';

class FakeSender implements PushSender {
  sent: { token: string; message: PushMessage }[] = [];
  result: SendResult = 'sent';
  async send(token: string, message: PushMessage): Promise<SendResult> {
    this.sent.push({ token, message });
    return this.result;
  }
}

const tick = () => new Promise((resolve) => setTimeout(resolve, 0));

let db: Db;
let games: GameService;
let sender: FakeSender;
let stop: () => void;
let alice: number;
let bob: number;

beforeEach(() => {
  db = openDb(':memory:');
  const questions = [];
  for (let i = 0; i < 40; i++) {
    questions.push({
      id: String(i),
      kategorie: ['History', 'Art', 'Sports', 'Geography'][i % 4],
      typ: 'multiple',
      frage: `Frage ${i}`,
      richtige_antwort: 'a',
      falsche_antworten: ['b', 'c', 'd'],
    });
  }
  importQuestions(db, questions);
  games = new GameService(db, () => 1_000_000);
  alice = createUser(db, 'alice', 0).user.id;
  bob = createUser(db, 'bob', 0).user.id;
  saveToken(db, alice, 'alice-phone', 'android', 'de', 0);
  saveToken(db, bob, 'bob-phone', 'ios', 'en', 0);
  sender = new FakeSender();
  stop = startPushNotifications(db, sender, () => {});
  return () => stop();
});

function playOwnQuestions(gameId: number, userId: number) {
  const game = games.getGame(gameId, userId, 'de');
  if (game.nextAction === 'choose_category') games.chooseCategory(gameId, userId, game.categoryOptions![0].key);
  for (let i = 0; i < 3; i++) {
    games.serveQuestion(gameId, userId, 'de');
    games.answer(gameId, userId, 0);
  }
}

describe('push notifications', () => {
  it('tells the opponent about a new game in their language', async () => {
    games.createGame(alice, bob);
    await tick();
    expect(sender.sent).toHaveLength(1);
    expect(sender.sent[0].token).toBe('bob-phone');
    expect(sender.sent[0].message.title).toBe('New game');
    expect(sender.sent[0].message.body).toBe('alice started a game against you.');
  });

  it('tells the player whose turn it is, not the one who just played', async () => {
    const id = games.createGame(alice, bob);
    playOwnQuestions(id, alice);
    await tick();
    const last = sender.sent.at(-1)!;
    expect(last.token).toBe('bob-phone');
    expect(last.message.title).toBe('Your turn');
    expect(last.message.data).toEqual({ gameId: String(id), type: 'your_turn' });
    expect(sender.sent.some((s) => s.token === 'alice-phone')).toBe(false);
  });

  it('tells the opponent when someone resigns', async () => {
    const id = games.createGame(alice, bob);
    games.resign(id, bob);
    await tick();
    const last = sender.sent.at(-1)!;
    expect(last.token).toBe('alice-phone');
    expect(last.message.body).toBe('bob hat aufgegeben. Du hast gewonnen.');
  });

  it('removes tokens the push service no longer accepts', async () => {
    sender.result = 'invalid_token';
    games.createGame(alice, bob);
    await tick();
    expect(tokensOf(db, bob)).toEqual([]);
    expect(tokensOf(db, alice)).toHaveLength(1);
  });
});

describe('database migration', () => {
  it('upgrades a database from the first release', () => {
    const old = new Database(':memory:');
    old.exec(SCHEMA);
    old.prepare("INSERT INTO users (id, nickname, token_hash, created_at) VALUES (1, 'a', 'x', 0), (2, 'b', 'y', 0)").run();
    old
      .prepare(
        "INSERT INTO games (player1_id, player2_id, status, created_at, last_move_at) VALUES (1, 2, 'active', 0, 0)",
      )
      .run();
    migrate(old);
    expect(old.prepare('SELECT difficulty FROM games').get()).toEqual({ difficulty: 'mixed' });
    expect(old.pragma('user_version', { simple: true })).toBe(1);
    migrate(old); // running it again changes nothing
    expect(old.pragma('user_version', { simple: true })).toBe(1);
  });
});
