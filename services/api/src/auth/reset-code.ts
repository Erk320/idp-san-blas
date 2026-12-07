import { randomInt } from 'crypto';

/** Sin letras ni números que se confunden al dictarlos (0/O, 1/I/L). */
const ALPHABET = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
export const RESET_CODE_TTL_MS = 24 * 60 * 60_000;
export const RESET_CODE_MAX_ATTEMPTS = 5;

/** Código de un solo uso, p. ej. `K7P-4QX`. */
export function newResetCode(): string {
  const chars = Array.from({ length: 6 }, () => ALPHABET[randomInt(ALPHABET.length)]);
  return `${chars.slice(0, 3).join('')}-${chars.slice(3).join('')}`;
}

/** Acepta minúsculas, espacios o sin guion: `k7p 4qx` → `K7P4QX`. */
export function normalizeResetCode(code: string): string {
  return code.toUpperCase().replace(/[^A-Z0-9]/g, '');
}
