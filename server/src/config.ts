export const config = {
  port: Number(process.env.PORT ?? 3000),
  host: process.env.HOST ?? '0.0.0.0',
  dbPath: process.env.DB_PATH ?? 'quizduel.db',
  /** Set to true behind a reverse proxy so rate limiting uses the client IP from X-Forwarded-For. */
  trustProxy: process.env.TRUST_PROXY === 'true',
  defaultLocale: 'de',
  supportedLocales: ['de', 'en'],
  /** How often stale games are checked in the background. */
  expirySweepIntervalMs: 10 * 60 * 1000,
  /** Firebase service account key (JSON). Push notifications are off without it. */
  fcmServiceAccountFile: process.env.FCM_SERVICE_ACCOUNT_FILE,
  /** Registrations allowed per IP and hour. */
  registrationLimitPerHour: 10,
};
