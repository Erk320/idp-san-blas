import { Injectable } from '@nestjs/common';

/**
 * Limitador de intentos en memoria (ventana fija por clave).
 * Suficiente para una sola instancia de la API en Render; con varias instancias
 * habría que moverlo a la base de datos.
 */
@Injectable()
export class RateLimiterService {
  private readonly hits = new Map<string, number[]>();

  /** Devuelve los minutos restantes de bloqueo si alguna clave superó el límite; si no, 0. */
  blockedFor(keys: string[], limit: number, windowMs: number, now = Date.now()): number {
    let waitMs = 0;
    for (const key of keys) {
      const recent = this.recent(key, windowMs, now);
      if (recent.length >= limit) {
        waitMs = Math.max(waitMs, recent[0] + windowMs - now);
      }
    }
    return waitMs > 0 ? Math.ceil(waitMs / 60_000) : 0;
  }

  record(keys: string[], windowMs: number, now = Date.now()): void {
    for (const key of keys) {
      const recent = this.recent(key, windowMs, now);
      recent.push(now);
      this.hits.set(key, recent);
    }
  }

  reset(keys: string[]): void {
    for (const key of keys) this.hits.delete(key);
  }

  private recent(key: string, windowMs: number, now: number): number[] {
    return (this.hits.get(key) ?? []).filter((t) => t > now - windowMs);
  }
}
