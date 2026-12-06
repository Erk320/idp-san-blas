import { applyDecorators } from '@nestjs/common';
import { IsDateString, Matches } from 'class-validator';

/** Fecha de calendario sin hora: `AAAA-MM-DD` (los días no dependen de la zona horaria). */
export const DAY_REGEX = /^\d{4}-\d{2}-\d{2}$/;
export const DAY_MSG = 'Fecha no válida. Formato: AAAA-MM-DD.';

/** Valida una fecha `AAAA-MM-DD` real (rechaza 2026-02-30). */
export const IsDay = () =>
  applyDecorators(
    Matches(DAY_REGEX, { message: DAY_MSG }),
    IsDateString({ strict: true }, { message: DAY_MSG }),
  );

/** `"2026-12-14"` → Date a medianoche UTC (columna `@db.Date`). */
export function dayToDate(day: string): Date {
  return new Date(`${day}T00:00:00.000Z`);
}

/** Date de una columna `@db.Date` → `"2026-12-14"`. */
export function dateToDay(date: Date): string {
  return date.toISOString().slice(0, 10);
}

/** `true` si es una fecha `AAAA-MM-DD` que existe en el calendario. */
export function isValidDay(value: string): boolean {
  if (!DAY_REGEX.test(value)) return false;
  const date = dayToDate(value);
  return !Number.isNaN(date.getTime()) && dateToDay(date) === value;
}
