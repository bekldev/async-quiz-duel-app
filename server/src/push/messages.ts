/** Notification texts per locale. Add a locale here when the app gets a new language. */
export type Notification =
  | { kind: 'new_game'; opponent: string }
  | { kind: 'your_turn'; opponent: string }
  | {
      kind: 'finished';
      opponent: string;
      result: 'won' | 'lost' | 'draw';
      reason: 'completed' | 'resigned' | 'inactive';
    };

type Texts = (n: Notification) => { title: string; body: string };

const de: Texts = (n) => {
  switch (n.kind) {
    case 'new_game':
      return { title: 'Neues Spiel', body: `${n.opponent} hat ein Spiel gegen dich gestartet.` };
    case 'your_turn':
      return { title: 'Du bist am Zug', body: `${n.opponent} hat gespielt. Jetzt bist du dran.` };
    case 'finished': {
      const title = `Spiel gegen ${n.opponent} beendet`;
      if (n.reason === 'resigned') return { title, body: `${n.opponent} hat aufgegeben. Du hast gewonnen.` };
      if (n.reason === 'inactive') {
        return n.result === 'won'
          ? { title, body: `${n.opponent} hat 7 Tage nicht gespielt. Du hast gewonnen.` }
          : { title, body: 'Du hast 7 Tage nicht gespielt und deshalb verloren.' };
      }
      const body = { won: 'Du hast gewonnen.', lost: 'Du hast verloren.', draw: 'Unentschieden.' }[n.result];
      return { title, body };
    }
  }
};

const en: Texts = (n) => {
  switch (n.kind) {
    case 'new_game':
      return { title: 'New game', body: `${n.opponent} started a game against you.` };
    case 'your_turn':
      return { title: 'Your turn', body: `${n.opponent} has played. Now it's your turn.` };
    case 'finished': {
      const title = `Game against ${n.opponent} is over`;
      if (n.reason === 'resigned') return { title, body: `${n.opponent} resigned. You won.` };
      if (n.reason === 'inactive') {
        return n.result === 'won'
          ? { title, body: `${n.opponent} didn't play for 7 days. You won.` }
          : { title, body: "You didn't play for 7 days and lost." };
      }
      const body = { won: 'You won.', lost: 'You lost.', draw: "It's a draw." }[n.result];
      return { title, body };
    }
  }
};

const texts: Record<string, Texts> = { de, en };

export function notificationText(locale: string, n: Notification): { title: string; body: string } {
  return (texts[locale] ?? de)(n);
}
