import type { Db } from '../db/db.js';
import type { GameService } from './games.js';

export type MatchResult = { status: 'matched'; gameId: number } | { status: 'queued' };

/** Pairs the user with the longest waiting searcher, or puts the user into the queue. */
export function joinQueue(db: Db, games: GameService, userId: number, now: number): MatchResult {
  return db.transaction((): MatchResult => {
    const waiting = db
      .prepare('SELECT user_id FROM matchmaking_queue WHERE user_id != ? ORDER BY created_at, rowid LIMIT 1')
      .get(userId) as { user_id: number } | undefined;
    if (waiting) {
      db.prepare('DELETE FROM matchmaking_queue WHERE user_id IN (?, ?)').run(waiting.user_id, userId);
      // The active searcher starts, the waiting player gets the game in "their turn".
      return { status: 'matched', gameId: games.createGame(userId, waiting.user_id) };
    }
    db.prepare('INSERT OR IGNORE INTO matchmaking_queue (user_id, created_at) VALUES (?, ?)').run(userId, now);
    return { status: 'queued' };
  })();
}

export function leaveQueue(db: Db, userId: number): void {
  db.prepare('DELETE FROM matchmaking_queue WHERE user_id = ?').run(userId);
}

export function isSearching(db: Db, userId: number): boolean {
  return db.prepare('SELECT 1 FROM matchmaking_queue WHERE user_id = ?').get(userId) !== undefined;
}
