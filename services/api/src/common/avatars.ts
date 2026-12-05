/**
 * Avatares predefinidos: la app los trae como íconos; el servidor solo guarda la clave.
 * 8 íconos × 3 colores = 24. Mantener sincronizado con apps/mobile.
 */
export const AVATAR_ICONS = ['guitar', 'piano', 'mic', 'drums', 'bass', 'dove', 'cross', 'note'];
export const AVATAR_COLORS = ['blue', 'green', 'orange'];

export const AVATAR_KEYS: string[] = AVATAR_ICONS.flatMap((icon) =>
  AVATAR_COLORS.map((color) => `${icon}_${color}`),
);

export const DEFAULT_AVATAR_KEY = 'note_blue';
