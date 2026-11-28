import { createHash, randomBytes } from 'node:crypto';
import type { Db } from '../db/db.js';
import { ApiError } from './errors.js';

export interface User {
  id: number;
  nickname: string;
}

const NICKNAME_PATTERN = /^[\p{L}\p{N}_-]{3,16}$/u;

export function hashToken(token: string): string {
  return createHash('sha256').update(token).digest('hex');
}

export function normalizeNickname(raw: unknown): string {
  if (typeof raw !== 'string') throw new ApiError(400, 'invalid_nickname');
  const nickname = raw.trim().normalize('NFC');
  if (!NICKNAME_PATTERN.test(nickname)) throw new ApiError(400, 'invalid_nickname');
  return nickname;
}

export function createUser(db: Db, rawNickname: unknown, now: number): { user: User; token: string } {
  const nickname = normalizeNickname(rawNickname);
  const token = randomBytes(32).toString('base64url');
  try {
    const result = db
      .prepare('INSERT INTO users (nickname, token_hash, created_at) VALUES (?, ?, ?)')
      .run(nickname, hashToken(token), now);
    return { user: { id: Number(result.lastInsertRowid), nickname }, token };
  } catch (err) {
    if ((err as { code?: string }).code === 'SQLITE_CONSTRAINT_UNIQUE') {
      throw new ApiError(409, 'nickname_taken');
    }
    throw err;
  }
}

export function userByToken(db: Db, token: string): User | undefined {
  return db.prepare('SELECT id, nickname FROM users WHERE token_hash = ?').get(hashToken(token)) as User | undefined;
}

export function userByNickname(db: Db, nickname: string): User | undefined {
  return db.prepare('SELECT id, nickname FROM users WHERE nickname = ?').get(nickname.trim()) as User | undefined;
}

export function userById(db: Db, id: number): User | undefined {
  return db.prepare('SELECT id, nickname FROM users WHERE id = ?').get(id) as User | undefined;
}
