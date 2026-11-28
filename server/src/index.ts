import { buildApp } from './app.js';
import { config } from './config.js';
import { openDb } from './db/db.js';

const db = openDb(config.dbPath);
const { app, games } = await buildApp({ db, logger: true });

// Games are also expired lazily on every read, this sweep catches the rest.
setInterval(() => games.expireStaleGames(), config.expirySweepIntervalMs).unref();

await app.listen({ port: config.port, host: config.host });
