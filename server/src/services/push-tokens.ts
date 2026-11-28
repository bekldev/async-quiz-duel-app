import type { Db } from '../db/db.js';

export interface PushToken {
  token: string;
  locale: string;
}

/** Stores a device token for the user. A token that belonged to another account moves to this one. */
export function saveToken(db: Db, userId: number, token: string, platform: string, locale: string, now: number): void {
  db.prepare(
    `INSERT INTO push_tokens (token, user_id, platform, locale, updated_at) VALUES (?, ?, ?, ?, ?)
     ON CONFLICT(token) DO UPDATE SET user_id = excluded.user_id, platform = excluded.platform,
       locale = excluded.locale, updated_at = excluded.updated_at`,
  ).run(token, userId, platform, locale, now);
}

export function removeToken(db: Db, userId: number, token: string): void {
  db.prepare('DELETE FROM push_tokens WHERE token = ? AND user_id = ?').run(token, userId);
}

export function tokensOf(db: Db, userId: number): PushToken[] {
  return db.prepare('SELECT token, locale FROM push_tokens WHERE user_id = ?').all(userId) as PushToken[];
}

export function deleteToken(db: Db, token: string): void {
  db.prepare('DELETE FROM push_tokens WHERE token = ?').run(token);
}
