import type { Db } from '../db/db.js';
import type { Difficulty } from '../domain/rules.js';
import type { GameService } from './games.js';

export type MatchResult = { status: 'matched'; gameId: number } | { status: 'queued' };

/**
 * Pairs the user with the longest waiting searcher who chose the same difficulty,
 * or puts the user into the queue.
 */
export function joinQueue(
  db: Db,
  games: GameService,
  userId: number,
  now: number,
  difficulty: Difficulty = 'mixed',
): MatchResult {
  return db.transaction((): MatchResult => {
    const waiting = db
      .prepare(
        `SELECT user_id FROM matchmaking_queue WHERE user_id != ? AND difficulty = ?
         ORDER BY created_at, rowid LIMIT 1`,
      )
      .get(userId, difficulty) as { user_id: number } | undefined;
    if (waiting) {
      db.prepare('DELETE FROM matchmaking_queue WHERE user_id IN (?, ?)').run(waiting.user_id, userId);
      // The active searcher starts, the waiting player gets the game in "their turn".
      return { status: 'matched', gameId: games.createGame(userId, waiting.user_id, difficulty) };
    }
    db.prepare(
      `INSERT INTO matchmaking_queue (user_id, created_at, difficulty) VALUES (?, ?, ?)
       ON CONFLICT(user_id) DO UPDATE SET difficulty = excluded.difficulty`,
    ).run(userId, now, difficulty);
    return { status: 'queued' };
  })();
}

export function leaveQueue(db: Db, userId: number): void {
  db.prepare('DELETE FROM matchmaking_queue WHERE user_id = ?').run(userId);
}

export function isSearching(db: Db, userId: number): boolean {
  return db.prepare('SELECT 1 FROM matchmaking_queue WHERE user_id = ?').get(userId) !== undefined;
}
