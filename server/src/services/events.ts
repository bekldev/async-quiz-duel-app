/**
 * Single place where game state changes are announced.
 * Push notifications can be added later by subscribing here, e.g.
 * `onGameEvent(e => { if (e.type === 'turn_changed') sendPush(e.userId, ...) })`.
 */
/** actorId is the player whose action caused the event, null if the server caused it (inactivity). */
export type GameEvent =
  | { type: 'game_created'; gameId: number; userIds: [number, number]; actorId: number }
  | { type: 'turn_changed'; gameId: number; userId: number }
  | {
      type: 'game_finished';
      gameId: number;
      userIds: [number, number];
      winnerId: number | null;
      reason: 'completed' | 'resigned' | 'inactive';
      actorId: number | null;
    };

type Listener = (event: GameEvent) => void;

const listeners = new Set<Listener>();

export function onGameEvent(listener: Listener): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

export function emitGameEvent(event: GameEvent): void {
  for (const listener of listeners) {
    try {
      listener(event);
    } catch (err) {
      console.error('game event listener failed', err);
    }
  }
}
