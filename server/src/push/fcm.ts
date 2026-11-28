import { createSign } from 'node:crypto';
import { readFileSync } from 'node:fs';

export interface PushMessage {
  title: string;
  body: string;
  /** Extra data for the app, e.g. the game id to open on tap. */
  data: Record<string, string>;
}

export type SendResult = 'sent' | 'invalid_token' | 'failed';

export interface PushSender {
  send(token: string, message: PushMessage): Promise<SendResult>;
}

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri?: string;
}

const SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';
const DEFAULT_TOKEN_URI = 'https://oauth2.googleapis.com/token';

/**
 * Sends notifications through the Firebase Cloud Messaging HTTP v1 API.
 * Authenticates with a service account key (JSON file from the Firebase console).
 */
export class FcmSender implements PushSender {
  private accessToken: { value: string; expiresAt: number } | undefined;

  constructor(private readonly account: ServiceAccount) {
    if (!account.project_id || !account.client_email || !account.private_key) {
      throw new Error('Firebase service account file is missing project_id, client_email or private_key');
    }
  }

  static fromFile(path: string): FcmSender {
    return new FcmSender(JSON.parse(readFileSync(path, 'utf8')) as ServiceAccount);
  }

  async send(token: string, message: PushMessage): Promise<SendResult> {
    const response = await fetch(
      `https://fcm.googleapis.com/v1/projects/${this.account.project_id}/messages:send`,
      {
        method: 'POST',
        headers: { authorization: `Bearer ${await this.oauthToken()}`, 'content-type': 'application/json' },
        body: JSON.stringify({
          message: {
            token,
            notification: { title: message.title, body: message.body },
            data: message.data,
            // A newer notification about the same game replaces the older one.
            android: { priority: 'high', notification: { tag: `game-${message.data.gameId ?? ''}` } },
            apns: { payload: { aps: { sound: 'default', 'thread-id': `game-${message.data.gameId ?? ''}` } } },
          },
        }),
      },
    );
    if (response.ok) return 'sent';
    const text = await response.text();
    // The app was uninstalled or the token expired.
    if (response.status === 404 || text.includes('UNREGISTERED') || text.includes('registration token')) {
      return 'invalid_token';
    }
    console.error(`FCM request failed with ${response.status}: ${text.slice(0, 300)}`);
    return 'failed';
  }

  /** OAuth access token for the service account, cached until shortly before it expires. */
  private async oauthToken(): Promise<string> {
    if (this.accessToken && this.accessToken.expiresAt > Date.now() + 60_000) return this.accessToken.value;
    const tokenUri = this.account.token_uri ?? DEFAULT_TOKEN_URI;
    const now = Math.floor(Date.now() / 1000);
    const header = base64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
    const claims = base64url(
      JSON.stringify({ iss: this.account.client_email, scope: SCOPE, aud: tokenUri, iat: now, exp: now + 3600 }),
    );
    const signature = createSign('RSA-SHA256').update(`${header}.${claims}`).sign(this.account.private_key, 'base64url');
    const response = await fetch(tokenUri, {
      method: 'POST',
      headers: { 'content-type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
        assertion: `${header}.${claims}.${signature}`,
      }),
    });
    if (!response.ok) throw new Error(`OAuth token request failed with ${response.status}`);
    const json = (await response.json()) as { access_token: string; expires_in: number };
    this.accessToken = { value: json.access_token, expiresAt: Date.now() + json.expires_in * 1000 };
    return json.access_token;
  }
}

function base64url(text: string): string {
  return Buffer.from(text).toString('base64url');
}
