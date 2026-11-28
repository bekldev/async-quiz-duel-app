import { describe, expect, it } from 'vitest';
import {
  ANSWER_GRACE_MS,
  ANSWER_TIME_MS,
  INACTIVITY_LIMIT_MS,
  canFillRound,
  correctChoiceIndex,
  decideWinner,
  inactivityOutcome,
  isCorrectChoice,
  isInactive,
  isTimedOut,
  phaseOf,
  pickRoundQuestions,
  resignOutcome,
  starterOf,
} from '../src/domain/rules.js';

const P1 = 1;
const P2 = 2;

describe('round order', () => {
  it('player 1 starts and the starter alternates every round', () => {
    expect([0, 1, 2, 3, 4, 5].map((r) => starterOf(r, P1, P2))).toEqual([P1, P2, P1, P2, P1, P2]);
  });

  it('starter picks the category, answers, then the opponent answers', () => {
    const round = { index: 0, starterId: P1, categoryChosen: false, answered: new Map<number, number>() };
    expect(phaseOf(round, P1, P2)).toEqual({ kind: 'choose_category', userId: P1 });
    round.categoryChosen = true;
    expect(phaseOf(round, P1, P2)).toEqual({ kind: 'answer', userId: P1 });
    round.answered.set(P1, 2);
    expect(phaseOf(round, P1, P2)).toEqual({ kind: 'answer', userId: P1 });
    round.answered.set(P1, 3);
    expect(phaseOf(round, P1, P2)).toEqual({ kind: 'answer', userId: P2 });
    round.answered.set(P2, 3);
    expect(phaseOf(round, P1, P2)).toEqual({ kind: 'round_complete' });
  });
});

describe('scoring', () => {
  it('more correct answers wins', () => {
    expect(decideWinner(new Map([[P1, 10], [P2, 7]]), P1, P2)).toEqual({ winnerId: P1 });
    expect(decideWinner(new Map([[P1, 3], [P2, 4]]), P1, P2)).toEqual({ winnerId: P2 });
  });

  it('equal scores are a draw', () => {
    expect(decideWinner(new Map([[P1, 9], [P2, 9]]), P1, P2)).toEqual({ winnerId: null });
    expect(decideWinner(new Map(), P1, P2)).toEqual({ winnerId: null });
  });

  it('grades multiple choice answers through the shown order', () => {
    const order = [2, 0, 3, 1]; // stored answer 0 (correct) is shown at index 1
    expect(isCorrectChoice('multiple', 1, order, null)).toBe(true);
    expect(isCorrectChoice('multiple', 0, order, null)).toBe(false);
    expect(correctChoiceIndex('multiple', order, null)).toBe(1);
  });

  it('grades true/false answers (0 = true, 1 = false)', () => {
    expect(isCorrectChoice('boolean', 0, null, true)).toBe(true);
    expect(isCorrectChoice('boolean', 1, null, false)).toBe(true);
    expect(isCorrectChoice('boolean', 0, null, false)).toBe(false);
    expect(correctChoiceIndex('boolean', null, false)).toBe(1);
  });
});

describe('timeouts', () => {
  it('a missing choice is always wrong', () => {
    expect(isCorrectChoice('multiple', null, [0, 1, 2, 3], null)).toBe(false);
    expect(isCorrectChoice('boolean', null, null, true)).toBe(false);
  });

  it('answers after the time limit plus grace are too late', () => {
    expect(isTimedOut(0, ANSWER_TIME_MS)).toBe(false);
    expect(isTimedOut(0, ANSWER_TIME_MS + ANSWER_GRACE_MS)).toBe(false);
    expect(isTimedOut(0, ANSWER_TIME_MS + ANSWER_GRACE_MS + 1)).toBe(true);
  });

  it('a game without a move for 7 days is lost by the player on turn', () => {
    expect(isInactive(0, INACTIVITY_LIMIT_MS)).toBe(false);
    expect(isInactive(0, INACTIVITY_LIMIT_MS + 1)).toBe(true);
    expect(inactivityOutcome(P1, P1, P2)).toEqual({ winnerId: P2 });
  });
});

describe('resign', () => {
  it('the resigning player loses', () => {
    expect(resignOutcome(P1, P1, P2)).toEqual({ winnerId: P2 });
    expect(resignOutcome(P2, P1, P2)).toEqual({ winnerId: P1 });
  });
});

describe('question selection', () => {
  it('picks at most one true/false question per round', () => {
    const candidates = [
      { id: 1, type: 'boolean' as const },
      { id: 2, type: 'boolean' as const },
      { id: 3, type: 'boolean' as const },
      { id: 4, type: 'multiple' as const },
      { id: 5, type: 'multiple' as const },
    ];
    for (let i = 0; i < 50; i++) {
      const picked = pickRoundQuestions(candidates)!;
      expect(picked).toHaveLength(3);
      expect(picked.filter((q) => q.type === 'boolean')).toHaveLength(1);
    }
  });

  it('returns null if not enough questions are available', () => {
    expect(pickRoundQuestions([{ id: 1, type: 'boolean' }, { id: 2, type: 'boolean' }, { id: 3, type: 'multiple' }])).toBeNull();
    expect(canFillRound(1, 5)).toBe(false);
    expect(canFillRound(2, 1)).toBe(true);
    expect(canFillRound(3, 0)).toBe(true);
  });
});
