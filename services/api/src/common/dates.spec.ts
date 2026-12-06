import { dateToDay, dayToDate, isValidDay } from './dates';

describe('fechas de calendario', () => {
  it('ida y vuelta sin depender de la zona horaria', () => {
    expect(dayToDate('2026-12-14').toISOString()).toBe('2026-12-14T00:00:00.000Z');
    expect(dateToDay(dayToDate('2026-12-14'))).toBe('2026-12-14');
    expect(dateToDay(dayToDate('2027-01-01'))).toBe('2027-01-01');
  });

  it('reconoce solo fechas reales AAAA-MM-DD', () => {
    expect(isValidDay('2026-12-13')).toBe(true);
    expect(isValidDay('2028-02-29')).toBe(true);
    for (const bad of ['2026-02-30', '2027-02-29', '2026-13-01', '2026-1-1', '13/12/2026', '']) {
      expect(isValidDay(bad)).toBe(false);
    }
  });
});
