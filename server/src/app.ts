import Fastify, { type FastifyRequest } from 'fastify';
import rateLimit from '@fastify/rate-limit';
import { config } from './config.js';
import type { Db } from './db/db.js';
import { DIFFICULTIES } from './domain/rules.js';
import type { PushSender } from './push/fcm.js';
import { startPushNotifications } from './push/notifier.js';
import { ApiError } from './services/errors.js';
import { GameService, type Clock } from './services/games.js';
import { isSearching, joinQueue, leaveQueue } from './services/matchmaking.js';
import { removeToken, saveToken } from './services/push-tokens.js';
import { createUser, type User, userByNickname, userByToken } from './services/users.js';

declare module 'fastify' {
  interface FastifyRequest {
    user: User;
  }
}

export interface AppOptions {
  db: Db;
  now?: Clock;
  random?: () => number;
  logger?: boolean;
  /** Sends push notifications for game events when set. */
  pushSender?: PushSender;
}

const difficulty = { type: 'string', enum: DIFFICULTIES } as const;

const idParams = {
  type: 'object',
  required: ['id'],
  properties: { id: { type: 'integer', minimum: 1 } },
} as const;

/** Picks the first supported locale from the Accept-Language header. */
function localeOf(request: FastifyRequest): string {
  const header = request.headers['accept-language'] ?? '';
  for (const part of header.split(',')) {
    const lang = part.split(';')[0].trim().toLowerCase().split('-')[0];
    if (config.supportedLocales.includes(lang)) return lang;
  }
  return config.defaultLocale;
}

export async function buildApp({ db, now = Date.now, random = Math.random, logger = false, pushSender }: AppOptions) {
  const app = Fastify({ logger, bodyLimit: 16 * 1024, trustProxy: config.trustProxy });
  const games = new GameService(db, now, random);
  if (pushSender) {
    const stop = startPushNotifications(db, pushSender, (msg) => app.log.error(msg));
    app.addHook('onClose', async () => stop());
  }

  await app.register(rateLimit, { global: false });

  app.setErrorHandler((error, request, reply) => {
    if (error instanceof ApiError) {
      return reply.status(error.statusCode).send({ error: error.code });
    }
    const err = error as { validation?: unknown; statusCode?: number; message?: string };
    if (err.validation) return reply.status(400).send({ error: 'invalid_request', message: err.message });
    if (err.statusCode === 429) return reply.status(429).send({ error: 'rate_limited' });
    if (err.statusCode && err.statusCode < 500) return reply.status(err.statusCode).send({ error: 'bad_request' });
    request.log.error(error);
    return reply.status(500).send({ error: 'internal_error' });
  });

  app.get('/health', async () => ({ ok: true }));

  app.post<{ Body: { nickname: string } }>(
    '/users',
    {
      config: { rateLimit: { max: config.registrationLimitPerHour, timeWindow: '1 hour' } },
      schema: {
        body: {
          type: 'object',
          required: ['nickname'],
          properties: { nickname: { type: 'string', maxLength: 64 } },
        },
      },
    },
    async (request, reply) => {
      const { user, token } = createUser(db, request.body.nickname, now());
      return reply.status(201).send({ user, token });
    },
  );

  // Everything below requires a bearer token.
  await app.register(async (authed) => {
    authed.decorateRequest('user', null as unknown as User);
    authed.addHook('onRequest', async (request) => {
      const match = /^Bearer (.+)$/.exec(request.headers.authorization ?? '');
      const user = match ? userByToken(db, match[1]) : undefined;
      if (!user) throw new ApiError(401, 'unauthorized');
      request.user = user;
    });

    authed.get('/me', async (request) => request.user);

    // Device token for push notifications. The language of the notifications follows Accept-Language.
    authed.put<{ Body: { token: string; platform: 'android' | 'ios' } }>(
      '/me/push-token',
      {
        schema: {
          body: {
            type: 'object',
            required: ['token', 'platform'],
            properties: {
              token: { type: 'string', minLength: 1, maxLength: 4096 },
              platform: { type: 'string', enum: ['android', 'ios'] },
            },
          },
        },
      },
      async (request, reply) => {
        saveToken(db, request.user.id, request.body.token, request.body.platform, localeOf(request), now());
        return reply.status(204).send();
      },
    );

    authed.delete<{ Body: { token: string } }>(
      '/me/push-token',
      {
        schema: {
          body: {
            type: 'object',
            required: ['token'],
            properties: { token: { type: 'string', minLength: 1, maxLength: 4096 } },
          },
        },
      },
      async (request, reply) => {
        removeToken(db, request.user.id, request.body.token);
        return reply.status(204).send();
      },
    );

    authed.get('/games', async (request) => {
      games.expireStaleGames();
      return { ...games.listGames(request.user.id, localeOf(request)), searching: isSearching(db, request.user.id) };
    });

    authed.post<{ Body: { opponentNickname: string; difficulty?: (typeof DIFFICULTIES)[number] } }>(
      '/games',
      {
        schema: {
          body: {
            type: 'object',
            required: ['opponentNickname'],
            properties: { opponentNickname: { type: 'string', minLength: 1, maxLength: 64 }, difficulty },
          },
        },
      },
      async (request, reply) => {
        const opponent = userByNickname(db, request.body.opponentNickname);
        if (!opponent) throw new ApiError(404, 'user_not_found');
        const id = games.createGame(request.user.id, opponent.id, request.body.difficulty ?? 'mixed');
        return reply.status(201).send(games.getGame(id, request.user.id, localeOf(request)));
      },
    );

    authed.post<{ Body: { difficulty?: (typeof DIFFICULTIES)[number] } | undefined }>(
      '/matchmaking',
      { schema: { body: { type: ['object', 'null'], properties: { difficulty } } } },
      async (request) => {
        const result = joinQueue(db, games, request.user.id, now(), request.body?.difficulty ?? 'mixed');
        if (result.status === 'queued') return { status: 'queued' };
        return { status: 'matched', game: games.getGame(result.gameId, request.user.id, localeOf(request)) };
      },
    );

    authed.delete('/matchmaking', async (request, reply) => {
      leaveQueue(db, request.user.id);
      return reply.status(204).send();
    });

    authed.get<{ Params: { id: number } }>('/games/:id', { schema: { params: idParams } }, async (request) => {
      games.expireStaleGames();
      return games.getGame(request.params.id, request.user.id, localeOf(request));
    });

    authed.post<{ Params: { id: number }; Body: { categoryKey: string } }>(
      '/games/:id/category',
      {
        schema: {
          params: idParams,
          body: {
            type: 'object',
            required: ['categoryKey'],
            properties: { categoryKey: { type: 'string', maxLength: 64 } },
          },
        },
      },
      async (request) => {
        games.chooseCategory(request.params.id, request.user.id, request.body.categoryKey);
        return games.getGame(request.params.id, request.user.id, localeOf(request));
      },
    );

    authed.post<{ Params: { id: number } }>('/games/:id/question', { schema: { params: idParams } }, async (request) =>
      games.serveQuestion(request.params.id, request.user.id, localeOf(request)),
    );

    authed.post<{ Params: { id: number }; Body: { choice: number | null } }>(
      '/games/:id/answer',
      {
        schema: {
          params: idParams,
          body: {
            type: 'object',
            required: ['choice'],
            properties: { choice: { type: ['integer', 'null'], minimum: 0, maximum: 3 } },
          },
        },
      },
      async (request) => games.answer(request.params.id, request.user.id, request.body.choice),
    );

    authed.post<{ Params: { id: number } }>('/games/:id/resign', { schema: { params: idParams } }, async (request) => {
      games.resign(request.params.id, request.user.id);
      return games.getGame(request.params.id, request.user.id, localeOf(request));
    });

    authed.post<{ Params: { id: number } }>(
      '/games/:id/rematch',
      { schema: { params: idParams } },
      async (request, reply) => {
        const id = games.rematch(request.params.id, request.user.id);
        return reply.status(201).send(games.getGame(id, request.user.id, localeOf(request)));
      },
    );
  });

  return { app, games };
}
