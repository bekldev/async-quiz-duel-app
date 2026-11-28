import { describe, expect, it } from 'vitest';
import { buildApp } from '../src/app.js';
import { config } from '../src/config.js';
import { openDb } from '../src/db/db.js';

describe('HTTP API', () => {
  it('rejects requests without a valid token', async () => {
    const { app } = await buildApp({ db: openDb(':memory:') });
    expect((await app.inject({ url: '/games' })).statusCode).toBe(401);
    expect((await app.inject({ url: '/games', headers: { authorization: 'Bearer nope' } })).statusCode).toBe(401);
  });

  it('registers a user and returns a token that works', async () => {
    const { app } = await buildApp({ db: openDb(':memory:') });
    const res = await app.inject({ method: 'POST', url: '/users', payload: { nickname: 'Quizmaster' } });
    expect(res.statusCode).toBe(201);
    const { token } = res.json();
    const me = await app.inject({ url: '/me', headers: { authorization: `Bearer ${token}` } });
    expect(me.json()).toMatchObject({ nickname: 'Quizmaster' });
  });

  it('rate limits registration', async () => {
    const { app } = await buildApp({ db: openDb(':memory:') });
    const codes: number[] = [];
    for (let i = 0; i <= config.registrationLimitPerHour; i++) {
      const res = await app.inject({ method: 'POST', url: '/users', payload: { nickname: `user${i}` } });
      codes.push(res.statusCode);
    }
    expect(codes.slice(0, -1).every((c) => c === 201)).toBe(true);
    expect(codes.at(-1)).toBe(429);
  });

  it('accepts matchmaking with and without a difficulty and stores push tokens', async () => {
    const db = openDb(':memory:');
    const { app } = await buildApp({ db });
    const register = async (nickname: string) =>
      (await app.inject({ method: 'POST', url: '/users', payload: { nickname } })).json().token as string;
    const auth = (token: string) => ({ authorization: `Bearer ${token}` });
    const a = await register('anna');
    const b = await register('bert');

    expect((await app.inject({ method: 'POST', url: '/matchmaking', headers: auth(a) })).json()).toEqual({
      status: 'queued',
    });
    const invalid = await app.inject({ method: 'POST', url: '/matchmaking', headers: auth(b), payload: { difficulty: 'extreme' } });
    expect(invalid.statusCode).toBe(400);
    const hard = await app.inject({ method: 'POST', url: '/matchmaking', headers: auth(b), payload: { difficulty: 'hard' } });
    expect(hard.json()).toEqual({ status: 'queued' }); // anna searches for mixed questions

    const saved = await app.inject({
      method: 'PUT',
      url: '/me/push-token',
      headers: { ...auth(a), 'accept-language': 'en-US,en;q=0.9' },
      payload: { token: 'device-1', platform: 'android' },
    });
    expect(saved.statusCode).toBe(204);
    expect(db.prepare('SELECT locale FROM push_tokens').get()).toEqual({ locale: 'en' });
  });
});
