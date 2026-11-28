import type { Db } from '../db/db.js';
import { type GameEvent, onGameEvent } from '../services/events.js';
import { deleteToken, tokensOf } from '../services/push-tokens.js';
import { userById } from '../services/users.js';
import type { PushSender } from './fcm.js';
import { type Notification, notificationText } from './messages.js';

/** Who gets which notification for a game event. The player who caused the event gets none. */
export function notificationsFor(db: Db, event: GameEvent): { userId: number; notification: Notification }[] {
  const nickname = (id: number) => userById(db, id)?.nickname ?? '?';
  switch (event.type) {
    case 'game_created': {
      const [p1, p2] = event.userIds;
      const recipient = event.actorId === p1 ? p2 : p1;
      return [{ userId: recipient, notification: { kind: 'new_game', opponent: nickname(event.actorId) } }];
    }
    case 'turn_changed': {
      const game = db.prepare('SELECT player1_id, player2_id FROM games WHERE id = ?').get(event.gameId) as
        | { player1_id: number; player2_id: number }
        | undefined;
      if (!game) return [];
      const opponent = event.userId === game.player1_id ? game.player2_id : game.player1_id;
      return [{ userId: event.userId, notification: { kind: 'your_turn', opponent: nickname(opponent) } }];
    }
    case 'game_finished': {
      const [p1, p2] = event.userIds;
      return event.userIds
        .filter((id) => id !== event.actorId)
        .map((id) => ({
          userId: id,
          notification: {
            kind: 'finished' as const,
            opponent: nickname(id === p1 ? p2 : p1),
            result: event.winnerId === null ? ('draw' as const) : event.winnerId === id ? ('won' as const) : ('lost' as const),
            reason: event.reason,
          },
        }));
    }
  }
}

/**
 * Sends push notifications for game events. Returns a function that stops it.
 * Sending happens in the background, failures are only logged.
 */
export function startPushNotifications(db: Db, sender: PushSender, log: (msg: string) => void = console.error) {
  return onGameEvent((event) => {
    for (const { userId, notification } of notificationsFor(db, event)) {
      for (const { token, locale } of tokensOf(db, userId)) {
        const { title, body } = notificationText(locale, notification);
        sender
          .send(token, { title, body, data: { gameId: String(event.gameId), type: notification.kind } })
          .then((result) => {
            if (result === 'invalid_token') deleteToken(db, token);
          })
          .catch((err: unknown) => log(`push notification failed: ${String(err)}`));
      }
    }
  });
}
