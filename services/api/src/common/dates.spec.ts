import { dateToDay, dayToDate } from './dates';

describe('fechas de calendario', () => {
  it('ida y vuelta sin depender de la zona horaria', () => {
    expect(dayToDate('2026-12-14').toISOString()).toBe('2026-12-14T00:00:00.000Z');
    expect(dateToDay(dayToDate('2026-12-14'))).toBe('2026-12-14');
    expect(dateToDay(dayToDate('2027-01-01'))).toBe('2027-01-01');
  });
});
