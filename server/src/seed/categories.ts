/**
 * Maps the English Open Trivia DB category names to language-neutral keys and labels per locale.
 * Add more locales by adding entries to `labels`.
 */
export const CATEGORIES: Record<string, { key: string; labels: Record<string, string> }> = {
  'General Knowledge': { key: 'general_knowledge', labels: { de: 'Allgemeinwissen', en: 'General Knowledge' } },
  'Entertainment: Books': { key: 'books', labels: { de: 'Bücher', en: 'Books' } },
  'Entertainment: Film': { key: 'film', labels: { de: 'Film', en: 'Film' } },
  'Entertainment: Music': { key: 'music', labels: { de: 'Musik', en: 'Music' } },
  'Entertainment: Musicals & Theatres': { key: 'musicals_theatre', labels: { de: 'Musicals & Theater', en: 'Musicals & Theatre' } },
  'Entertainment: Television': { key: 'television', labels: { de: 'Fernsehen', en: 'Television' } },
  'Entertainment: Video Games': { key: 'video_games', labels: { de: 'Videospiele', en: 'Video Games' } },
  'Entertainment: Board Games': { key: 'board_games', labels: { de: 'Brettspiele', en: 'Board Games' } },
  'Entertainment: Comics': { key: 'comics', labels: { de: 'Comics', en: 'Comics' } },
  'Entertainment: Japanese Anime & Manga': { key: 'anime_manga', labels: { de: 'Anime & Manga', en: 'Anime & Manga' } },
  'Entertainment: Cartoon & Animations': { key: 'cartoons', labels: { de: 'Zeichentrick & Animation', en: 'Cartoons & Animation' } },
  'Science & Nature': { key: 'science_nature', labels: { de: 'Wissenschaft & Natur', en: 'Science & Nature' } },
  'Science: Computers': { key: 'computers', labels: { de: 'Computer', en: 'Computers' } },
  'Science: Mathematics': { key: 'mathematics', labels: { de: 'Mathematik', en: 'Mathematics' } },
  'Science: Gadgets': { key: 'gadgets', labels: { de: 'Technik & Gadgets', en: 'Gadgets' } },
  Mythology: { key: 'mythology', labels: { de: 'Mythologie', en: 'Mythology' } },
  Sports: { key: 'sports', labels: { de: 'Sport', en: 'Sports' } },
  Geography: { key: 'geography', labels: { de: 'Geografie', en: 'Geography' } },
  History: { key: 'history', labels: { de: 'Geschichte', en: 'History' } },
  Politics: { key: 'politics', labels: { de: 'Politik', en: 'Politics' } },
  Art: { key: 'art', labels: { de: 'Kunst', en: 'Art' } },
  Celebrities: { key: 'celebrities', labels: { de: 'Prominente', en: 'Celebrities' } },
  Animals: { key: 'animals', labels: { de: 'Tiere', en: 'Animals' } },
  Vehicles: { key: 'vehicles', labels: { de: 'Fahrzeuge', en: 'Vehicles' } },
};

/** Fallback for unknown names: a slug as key and the original name as label. */
export function categoryFor(name: string): { key: string; labels: Record<string, string> } {
  const known = CATEGORIES[name.trim()];
  if (known) return known;
  const key = name
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_|_$/g, '');
  return { key: key || 'other', labels: { de: name.trim(), en: name.trim() } };
}
