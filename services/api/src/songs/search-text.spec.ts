import { buildSearchText, normalizeForSearch } from './search-text';

describe('texto de búsqueda', () => {
  it('quita tildes, mayúsculas y espacios repetidos', () => {
    expect(normalizeForSearch('  Cuán GRANDE   es Él ñandú ')).toBe('cuan grande es el nandu');
  });

  it('quita acordes aunque partan una palabra, directivas y comentarios', () => {
    const text = buildSearchText(
      'Cuán grande es Él',
      'Tradicional',
      '{title: X}\n# nota interna\n{start_of_chorus}\n[G]Mi cora[C]zón en[D/F#]tona\n{end_of_chorus}',
    );
    expect(text).toBe('cuan grande es el tradicional mi corazon entona');
  });

  it('autor vacío', () => {
    expect(buildSearchText('Alabad', null, '[A]Alabad')).toBe('alabad alabad');
  });
});
