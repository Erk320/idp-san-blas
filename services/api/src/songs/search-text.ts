/** Quita tildes, pasa a minúsculas y colapsa espacios: "Corazón  Él" → "corazon el". */
export function normalizeForSearch(text: string): string {
  return text
    .normalize('NFD')
    .replace(/\p{M}/gu, '')
    .toLowerCase()
    .replace(/\s+/g, ' ')
    .trim();
}

/**
 * Texto de búsqueda de una alabanza: título, autor y letra sin directivas ChordPro
 * (`{…}`), comentarios de archivo (`# …`) ni acordes (`[…]`). Así "corazón" encuentra
 * `Mi cora[C]zón` aunque el acorde parta la palabra.
 */
export function buildSearchText(title: string, author: string | null | undefined, content: string) {
  const lyrics = content
    .split(/\r?\n/)
    .filter((line) => !line.trim().startsWith('#'))
    .join('\n')
    .replace(/\{[^}]*\}/g, ' ')
    .replace(/\[[^\]]*\]/g, '');
  return normalizeForSearch(`${title} ${author ?? ''} ${lyrics}`);
}
