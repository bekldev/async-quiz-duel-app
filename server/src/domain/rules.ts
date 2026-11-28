/**
 * Pure game rules. No database access here, so everything can be unit tested.
 */

export const ROUNDS_PER_GAME = 6;
export const QUESTIONS_PER_ROUND = 3;
export const CATEGORY_CHOICES = 3;
export const ANSWER_TIME_MS = 20_000;
/** Extra time accepted on the server to cover network latency. */
export const ANSWER_GRACE_MS = 2_000;
export const INACTIVITY_LIMIT_MS = 7 * 24 * 60 * 60 * 1000;

export type QuestionType = 'multiple' | 'boolean';

/** Question difficulty of a game. 'mixed' uses all questions. */
export const DIFFICULTIES = ['mixed', 'easy', 'medium', 'hard'] as const;
export type Difficulty = (typeof DIFFICULTIES)[number];

/** Player 1 starts round 0, then the starting player alternates. */
export function starterOf(roundIndex: number, player1: number, player2: number): number {
  return roundIndex % 2 === 0 ? player1 : player2;
}

export function otherPlayer(userId: number, player1: number, player2: number): number {
  return userId === player1 ? player2 : player1;
}

export interface RoundProgress {
  index: number;
  starterId: number;
  categoryChosen: boolean;
  /** Number of finished answers per user id in this round. */
  answered: Map<number, number>;
}

export type Phase =
  | { kind: 'choose_category'; userId: number }
  | { kind: 'answer'; userId: number }
  | { kind: 'round_complete' };

/**
 * Who has to act next in the given round, and what they have to do.
 * The starter picks a category and answers first, then the other player answers.
 */
export function phaseOf(round: RoundProgress, player1: number, player2: number): Phase {
  const starter = round.starterId;
  const second = otherPlayer(starter, player1, player2);
  if (!round.categoryChosen) return { kind: 'choose_category', userId: starter };
  if ((round.answered.get(starter) ?? 0) < QUESTIONS_PER_ROUND) return { kind: 'answer', userId: starter };
  if ((round.answered.get(second) ?? 0) < QUESTIONS_PER_ROUND) return { kind: 'answer', userId: second };
  return { kind: 'round_complete' };
}

export interface Outcome {
  winnerId: number | null; // null means draw
}

/** Whoever answered more questions correctly wins. Equal scores are a draw. */
export function decideWinner(scores: Map<number, number>, player1: number, player2: number): Outcome {
  const s1 = scores.get(player1) ?? 0;
  const s2 = scores.get(player2) ?? 0;
  if (s1 === s2) return { winnerId: null };
  return { winnerId: s1 > s2 ? player1 : player2 };
}

/** A resigning player loses, the opponent wins. */
export function resignOutcome(resigningId: number, player1: number, player2: number): Outcome {
  return { winnerId: otherPlayer(resigningId, player1, player2) };
}

/** A game without a move for too long is lost by the player who is on turn. */
export function isInactive(lastMoveAt: number, now: number): boolean {
  return now - lastMoveAt > INACTIVITY_LIMIT_MS;
}

export function inactivityOutcome(turnUserId: number, player1: number, player2: number): Outcome {
  return { winnerId: otherPlayer(turnUserId, player1, player2) };
}

/** True if an answer that arrives at `answeredAt` is too late. */
export function isTimedOut(servedAt: number, answeredAt: number): boolean {
  return answeredAt - servedAt > ANSWER_TIME_MS + ANSWER_GRACE_MS;
}

export interface CandidateQuestion {
  id: number;
  type: QuestionType;
}

/**
 * Picks the questions for a round from the unused questions of a category.
 * At most one true/false question is allowed per round.
 * Returns null if the category does not have enough suitable questions.
 */
export function pickRoundQuestions<T extends CandidateQuestion>(
  candidates: T[],
  random: () => number = Math.random,
): T[] | null {
  const picked: T[] = [];
  let hasBoolean = false;
  for (const q of shuffle(candidates, random)) {
    if (q.type === 'boolean') {
      if (hasBoolean) continue;
      hasBoolean = true;
    }
    picked.push(q);
    if (picked.length === QUESTIONS_PER_ROUND) return picked;
  }
  return null;
}

/** True if a set of unused questions is enough for one round. */
export function canFillRound(multipleCount: number, booleanCount: number): boolean {
  return multipleCount + Math.min(booleanCount, 1) >= QUESTIONS_PER_ROUND;
}

export function shuffle<T>(items: readonly T[], random: () => number = Math.random): T[] {
  const result = [...items];
  for (let i = result.length - 1; i > 0; i--) {
    const j = Math.floor(random() * (i + 1));
    [result[i], result[j]] = [result[j], result[i]];
  }
  return result;
}

/**
 * Grades a choice.
 * Multiple choice: `optionOrder` maps displayed positions to stored answers, stored answer 0 is correct.
 * True/false: choice 0 means "true", choice 1 means "false".
 * A null choice (timeout) is always wrong.
 */
export function isCorrectChoice(
  type: QuestionType,
  choice: number | null,
  optionOrder: number[] | null,
  correctBool: boolean | null,
): boolean {
  if (choice === null) return false;
  if (type === 'boolean') return (choice === 0) === correctBool;
  return optionOrder !== null && optionOrder[choice] === 0;
}

/**
 * Translates the choice of one player into the answer order shown to another player.
 * Multiple choice answers are shuffled per player, true/false answers are not.
 */
export function translateChoice(
  type: QuestionType,
  choice: number | null,
  fromOrder: number[] | null,
  toOrder: number[] | null,
): number | null {
  if (choice === null || type === 'boolean') return choice;
  return toOrder!.indexOf(fromOrder![choice]);
}

/** The displayed index of the correct answer. */
export function correctChoiceIndex(type: QuestionType, optionOrder: number[] | null, correctBool: boolean | null): number {
  if (type === 'boolean') return correctBool ? 0 : 1;
  return optionOrder!.indexOf(0);
}

export function answerCount(type: QuestionType): number {
  return type === 'boolean' ? 2 : 4;
}
