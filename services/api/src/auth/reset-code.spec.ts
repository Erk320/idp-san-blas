import { newResetCode, normalizeResetCode } from './reset-code';

describe('códigos de restablecimiento', () => {
  it('tienen formato XXX-XXX sin caracteres confusos', () => {
    for (let i = 0; i < 200; i++) {
      expect(newResetCode()).toMatch(/^[A-HJKMNP-Z2-9]{3}-[A-HJKMNP-Z2-9]{3}$/);
    }
  });

  it('se normalizan al escribirlos', () => {
    expect(normalizeResetCode(' k7p 4qx ')).toBe('K7P4QX');
    expect(normalizeResetCode('K7P-4QX')).toBe('K7P4QX');
  });
});
