import { Injectable } from '@nestjs/common';
import { Observable, Subject } from 'rxjs';

/**
 * Tipos de evento que viajan por `GET /stream`:
 * - `comment`, `announcement`: para todos los usuarios activos.
 * - `users`: altas y cambios de cuentas, solo para admins.
 * - `session`: `{ userId }`, solo para ese usuario: su cuenta cambió y debe revalidarla.
 */
export type StreamEventType = 'comment' | 'announcement' | 'users' | 'session' | 'sync';

export interface StreamEvent {
  type: StreamEventType;
  data: object;
}

/**
 * Bus de eventos en memoria. Render corre una sola instancia, así que basta con un Subject;
 * los clientes que se pierden un evento (servidor dormido, reconexión) recargan al reconectar.
 */
@Injectable()
export class RealtimeService {
  private readonly subject = new Subject<StreamEvent>();

  get events(): Observable<StreamEvent> {
    return this.subject.asObservable();
  }

  emit(type: StreamEventType, data: object): void {
    this.subject.next({ type, data });
  }
}
