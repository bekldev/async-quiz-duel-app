import { buildApp } from './app.js';
import { config } from './config.js';
import { openDb } from './db/db.js';
import { FcmSender } from './push/fcm.js';

const db = openDb(config.dbPath);
const pushSender = config.fcmServiceAccountFile ? FcmSender.fromFile(config.fcmServiceAccountFile) : undefined;
const { app, games } = await buildApp({ db, logger: true, pushSender });
app.log.info(pushSender ? 'push notifications enabled' : 'push notifications disabled (FCM_SERVICE_ACCOUNT_FILE not set)');

// Games are also expired lazily on every read, this sweep catches the rest.
setInterval(() => games.expireStaleGames(), config.expirySweepIntervalMs).unref();

await app.listen({ port: config.port, host: config.host });
