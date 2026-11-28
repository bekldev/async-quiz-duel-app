/**
 * Maps the English Open Trivia DB category names to language-neutral keys and German labels.
 * Add more locales by adding entries to `labels`.
 */
export const CATEGORIES: Record<string, { key: string; labels: Record<string, string> }> = {
  'General Knowledge': { key: 'general_knowledge', labels: { de: 'Allgemeinwissen' } },
  'Entertainment: Books': { key: 'books', labels: { de: 'Bücher' } },
  'Entertainment: Film': { key: 'film', labels: { de: 'Film' } },
  'Entertainment: Music': { key: 'music', labels: { de: 'Musik' } },
  'Entertainment: Musicals & Theatres': { key: 'musicals_theatre', labels: { de: 'Musicals & Theater' } },
  'Entertainment: Television': { key: 'television', labels: { de: 'Fernsehen' } },
  'Entertainment: Video Games': { key: 'video_games', labels: { de: 'Videospiele' } },
  'Entertainment: Board Games': { key: 'board_games', labels: { de: 'Brettspiele' } },
  'Entertainment: Comics': { key: 'comics', labels: { de: 'Comics' } },
  'Entertainment: Japanese Anime & Manga': { key: 'anime_manga', labels: { de: 'Anime & Manga' } },
  'Entertainment: Cartoon & Animations': { key: 'cartoons', labels: { de: 'Zeichentrick & Animation' } },
  'Science & Nature': { key: 'science_nature', labels: { de: 'Wissenschaft & Natur' } },
  'Science: Computers': { key: 'computers', labels: { de: 'Computer' } },
  'Science: Mathematics': { key: 'mathematics', labels: { de: 'Mathematik' } },
  'Science: Gadgets': { key: 'gadgets', labels: { de: 'Technik & Gadgets' } },
  Mythology: { key: 'mythology', labels: { de: 'Mythologie' } },
  Sports: { key: 'sports', labels: { de: 'Sport' } },
  Geography: { key: 'geography', labels: { de: 'Geografie' } },
  History: { key: 'history', labels: { de: 'Geschichte' } },
  Politics: { key: 'politics', labels: { de: 'Politik' } },
  Art: { key: 'art', labels: { de: 'Kunst' } },
  Celebrities: { key: 'celebrities', labels: { de: 'Prominente' } },
  Animals: { key: 'animals', labels: { de: 'Tiere' } },
  Vehicles: { key: 'vehicles', labels: { de: 'Fahrzeuge' } },
};

/** Fallback for unknown names: a slug as key and the original name as label. */
export function categoryFor(name: string): { key: string; labels: Record<string, string> } {
  const known = CATEGORIES[name.trim()];
  if (known) return known;
  const key = name
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_|_$/g, '');
  return { key: key || 'other', labels: { de: name.trim() } };
}
