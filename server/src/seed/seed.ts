/**
 * Imports questions from a JSON file (default: data/quizfragen_de.json).
 * Usage: npm run seed -- [path/to/file.json] [--locale de]
 * Running it again updates existing questions (matched by their source id).
 *
 * The German file creates the questions. A file for another locale (same ids and fields,
 * texts translated) only adds translations for questions that already exist.
 */
import { readFileSync } from 'node:fs';
import { config } from '../config.js';
import { type Db, openDb } from '../db/db.js';
import { CATEGORIES, categoryFor } from './categories.js';

const BASE_LOCALE = 'de';

export interface RawQuestion {
  id: string | number;
  kategorie: string;
  schwierigkeit?: string;
  typ: string;
  frage: string;
  richtige_antwort: string;
  falsche_antworten: string[];
}

const ENTITIES: Record<string, string> = { amp: '&', quot: '"', apos: "'", lt: '<', gt: '>', nbsp: ' ' };

/** The source data may still contain HTML entities from Open Trivia DB. */
export function decodeEntities(text: string): string {
  return text
    .replace(/&#(\d+);/g, (_, n) => String.fromCodePoint(Number(n)))
    .replace(/&#x([0-9a-f]+);/gi, (_, n) => String.fromCodePoint(parseInt(n, 16)))
    .replace(/&([a-z]+);/gi, (match, name) => ENTITIES[name.toLowerCase()] ?? match)
    .trim();
}

export function parseBoolean(value: string): boolean | null {
  const v = value.trim().toLowerCase();
  if (['wahr', 'true', 'richtig', 'ja'].includes(v)) return true;
  if (['falsch', 'false', 'nein'].includes(v)) return false;
  return null;
}

export function importQuestions(
  db: Db,
  questions: RawQuestion[],
  locale: string = BASE_LOCALE,
): { imported: number; skipped: number } {
  if (locale !== BASE_LOCALE) return importTranslations(db, questions, locale);
  const upsertCategory = db.prepare('INSERT INTO categories (key) VALUES (?) ON CONFLICT(key) DO NOTHING');
  const categoryId = db.prepare('SELECT id FROM categories WHERE key = ?');
  const upsertCategoryLabel = db.prepare(
    `INSERT INTO category_translations (category_id, locale, name) VALUES (?, ?, ?)
     ON CONFLICT(category_id, locale) DO UPDATE SET name = excluded.name`,
  );
  const upsertQuestion = db.prepare(
    `INSERT INTO questions (source_id, category_id, difficulty, type, correct_bool) VALUES (?, ?, ?, ?, ?)
     ON CONFLICT(source_id) DO UPDATE SET category_id = excluded.category_id, difficulty = excluded.difficulty,
       type = excluded.type, correct_bool = excluded.correct_bool`,
  );
  const questionId = db.prepare('SELECT id FROM questions WHERE source_id = ?');
  const upsertText = db.prepare(
    `INSERT INTO question_translations (question_id, locale, text, correct_answer, wrong_answers) VALUES (?, ?, ?, ?, ?)
     ON CONFLICT(question_id, locale) DO UPDATE SET text = excluded.text,
       correct_answer = excluded.correct_answer, wrong_answers = excluded.wrong_answers`,
  );

  let imported = 0;
  let skipped = 0;
  const skip = (q: RawQuestion, reason: string) => {
    skipped++;
    console.warn(`skipping question ${q?.id}: ${reason}`);
  };

  db.transaction(() => {
    for (const q of questions) {
      if (!q || q.id === undefined || !q.kategorie || !q.frage || typeof q.richtige_antwort !== 'string') {
        skip(q, 'missing fields');
        continue;
      }
      const category = categoryFor(q.kategorie);
      upsertCategory.run(category.key);
      const catId = (categoryId.get(category.key) as { id: number }).id;
      for (const [locale, name] of Object.entries(category.labels)) upsertCategoryLabel.run(catId, locale, name);

      const text = decodeEntities(q.frage);
      const difficulty = q.schwierigkeit?.toLowerCase() ?? null;

      if (q.typ === 'boolean') {
        const value = parseBoolean(decodeEntities(q.richtige_antwort));
        if (value === null) {
          skip(q, `unknown boolean answer "${q.richtige_antwort}"`);
          continue;
        }
        // Only the boolean is stored, the app shows localized "Wahr"/"Falsch" labels.
        upsertQuestion.run(String(q.id), catId, difficulty, 'boolean', value ? 1 : 0);
        const id = (questionId.get(String(q.id)) as { id: number }).id;
        upsertText.run(id, BASE_LOCALE, text, null, null);
      } else if (q.typ === 'multiple') {
        const wrong = (q.falsche_antworten ?? []).map(decodeEntities);
        if (wrong.length !== 3) {
          skip(q, 'multiple choice question needs exactly 3 wrong answers');
          continue;
        }
        upsertQuestion.run(String(q.id), catId, difficulty, 'multiple', null);
        const id = (questionId.get(String(q.id)) as { id: number }).id;
        upsertText.run(id, BASE_LOCALE, text, decodeEntities(q.richtige_antwort), JSON.stringify(wrong));
      } else {
        skip(q, `unknown type "${q.typ}"`);
        continue;
      }
      imported++;
    }
  })();
  return { imported, skipped };
}

/** Adds texts in another locale to existing questions, matched by source id. */
function importTranslations(db: Db, questions: RawQuestion[], locale: string): { imported: number; skipped: number } {
  const find = db.prepare('SELECT id, type FROM questions WHERE source_id = ?');
  // Category labels for this locale come from categories.ts.
  const categories = db.prepare('SELECT id, key FROM categories').all() as { id: number; key: string }[];
  const upsertLabel = db.prepare(
    `INSERT INTO category_translations (category_id, locale, name) VALUES (?, ?, ?)
     ON CONFLICT(category_id, locale) DO UPDATE SET name = excluded.name`,
  );
  for (const c of categories) {
    const label = Object.values(CATEGORIES).find((known) => known.key === c.key)?.labels[locale];
    if (label) upsertLabel.run(c.id, locale, label);
  }
  const upsertText = db.prepare(
    `INSERT INTO question_translations (question_id, locale, text, correct_answer, wrong_answers) VALUES (?, ?, ?, ?, ?)
     ON CONFLICT(question_id, locale) DO UPDATE SET text = excluded.text,
       correct_answer = excluded.correct_answer, wrong_answers = excluded.wrong_answers`,
  );
  let imported = 0;
  let skipped = 0;
  db.transaction(() => {
    for (const q of questions) {
      const existing = q && (find.get(String(q.id)) as { id: number; type: string } | undefined);
      if (!existing || !q.frage) {
        skipped++;
        continue;
      }
      if (existing.type === 'boolean') {
        upsertText.run(existing.id, locale, decodeEntities(q.frage), null, null);
      } else {
        const wrong = (q.falsche_antworten ?? []).map(decodeEntities);
        if (wrong.length !== 3 || typeof q.richtige_antwort !== 'string') {
          skipped++;
          continue;
        }
        upsertText.run(existing.id, locale, decodeEntities(q.frage), decodeEntities(q.richtige_antwort), JSON.stringify(wrong));
      }
      imported++;
    }
  })();
  return { imported, skipped };
}

// Run as script.
if (process.argv[1] && /seed\.(ts|js)$/.test(process.argv[1])) {
  const args = process.argv.slice(2);
  const localeFlag = args.indexOf('--locale');
  const locale = localeFlag >= 0 ? args.splice(localeFlag, 2)[1] : BASE_LOCALE;
  const file = args[0] ?? 'data/quizfragen_de.json';
  const raw = JSON.parse(readFileSync(file, 'utf8'));
  const questions: RawQuestion[] = Array.isArray(raw) ? raw : (raw.fragen ?? raw.questions ?? []);
  const db = openDb(config.dbPath);
  const { imported, skipped } = importQuestions(db, questions, locale);
  console.log(`imported ${imported} questions (${locale}) from ${file} into ${config.dbPath}, skipped ${skipped}`);
  db.close();
}
