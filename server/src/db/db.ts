import Database from 'better-sqlite3';

export type Db = Database.Database;

/** Schema of the first release. Later changes go into MIGRATIONS. */
export const SCHEMA = `
CREATE TABLE IF NOT EXISTS users (
  id          INTEGER PRIMARY KEY,
  nickname    TEXT NOT NULL UNIQUE COLLATE NOCASE,
  token_hash  TEXT NOT NULL UNIQUE,
  created_at  INTEGER NOT NULL
);

-- Language-neutral category. "key" doubles as translation key.
CREATE TABLE IF NOT EXISTS categories (
  id   INTEGER PRIMARY KEY,
  key  TEXT NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS category_translations (
  category_id INTEGER NOT NULL REFERENCES categories(id),
  locale      TEXT NOT NULL,
  name        TEXT NOT NULL,
  PRIMARY KEY (category_id, locale)
);

-- Language-neutral question data. For true/false questions the answer is a boolean here.
CREATE TABLE IF NOT EXISTS questions (
  id            INTEGER PRIMARY KEY,
  source_id     TEXT NOT NULL UNIQUE,
  category_id   INTEGER NOT NULL REFERENCES categories(id),
  difficulty    TEXT,
  type          TEXT NOT NULL CHECK (type IN ('multiple', 'boolean')),
  correct_bool  INTEGER CHECK (correct_bool IN (0, 1))
);

-- Localized text. For multiple choice questions: correct answer plus three wrong answers (JSON array).
CREATE TABLE IF NOT EXISTS question_translations (
  question_id     INTEGER NOT NULL REFERENCES questions(id),
  locale          TEXT NOT NULL,
  text            TEXT NOT NULL,
  correct_answer  TEXT,
  wrong_answers   TEXT,
  PRIMARY KEY (question_id, locale)
);

CREATE TABLE IF NOT EXISTS games (
  id            INTEGER PRIMARY KEY,
  player1_id    INTEGER NOT NULL REFERENCES users(id),
  player2_id    INTEGER NOT NULL REFERENCES users(id),
  status        TEXT NOT NULL CHECK (status IN ('active', 'finished')),
  current_round INTEGER NOT NULL DEFAULT 0,
  turn_user_id  INTEGER REFERENCES users(id),
  winner_id     INTEGER REFERENCES users(id),
  end_reason    TEXT CHECK (end_reason IN ('completed', 'resigned', 'inactive')),
  created_at    INTEGER NOT NULL,
  last_move_at  INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS games_player1 ON games(player1_id);
CREATE INDEX IF NOT EXISTS games_player2 ON games(player2_id);
CREATE INDEX IF NOT EXISTS games_active ON games(status, last_move_at);

CREATE TABLE IF NOT EXISTS rounds (
  game_id          INTEGER NOT NULL REFERENCES games(id),
  round_index      INTEGER NOT NULL,
  starter_id       INTEGER NOT NULL REFERENCES users(id),
  category_options TEXT NOT NULL, -- JSON array of category ids
  category_id      INTEGER REFERENCES categories(id),
  PRIMARY KEY (game_id, round_index)
);

CREATE TABLE IF NOT EXISTS round_questions (
  game_id     INTEGER NOT NULL,
  round_index INTEGER NOT NULL,
  position    INTEGER NOT NULL,
  question_id INTEGER NOT NULL REFERENCES questions(id),
  PRIMARY KEY (game_id, round_index, position),
  UNIQUE (game_id, question_id)
);

-- One row per served question and player. answered_at is NULL while the timer runs.
CREATE TABLE IF NOT EXISTS answers (
  game_id      INTEGER NOT NULL,
  round_index  INTEGER NOT NULL,
  position     INTEGER NOT NULL,
  user_id      INTEGER NOT NULL REFERENCES users(id),
  option_order TEXT,    -- JSON array, displayed index -> stored answer index (multiple choice only)
  served_at    INTEGER NOT NULL,
  answered_at  INTEGER,
  choice       INTEGER, -- displayed index, NULL on timeout
  correct      INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (game_id, round_index, position, user_id)
);

CREATE TABLE IF NOT EXISTS matchmaking_queue (
  user_id    INTEGER PRIMARY KEY REFERENCES users(id),
  created_at INTEGER NOT NULL
);
`;

/**
 * Schema changes after the first release. Each entry runs exactly once, in order,
 * tracked by SQLite's user_version. Append new entries, never edit old ones.
 */
const MIGRATIONS: string[] = [
  // 1: difficulty per game and per matchmaking search, device tokens for push notifications
  `ALTER TABLE games ADD COLUMN difficulty TEXT NOT NULL DEFAULT 'mixed';
   ALTER TABLE matchmaking_queue ADD COLUMN difficulty TEXT NOT NULL DEFAULT 'mixed';
   CREATE TABLE push_tokens (
     token      TEXT PRIMARY KEY,
     user_id    INTEGER NOT NULL REFERENCES users(id),
     platform   TEXT NOT NULL,
     locale     TEXT NOT NULL,
     updated_at INTEGER NOT NULL
   );
   CREATE INDEX push_tokens_user ON push_tokens(user_id);`,
];

export function migrate(db: Db): void {
  const version = db.pragma('user_version', { simple: true }) as number;
  for (let v = version; v < MIGRATIONS.length; v++) {
    db.transaction(() => {
      db.exec(MIGRATIONS[v]);
      db.pragma(`user_version = ${v + 1}`);
    })();
  }
}

export function openDb(path: string): Db {
  const db = new Database(path);
  db.pragma('journal_mode = WAL');
  db.pragma('foreign_keys = ON');
  db.exec(SCHEMA);
  migrate(db);
  return db;
}
