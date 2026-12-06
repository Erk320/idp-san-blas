import { Injectable } from '@nestjs/common';
import { Observable, Subject } from 'rxjs';

/** Tipos de evento que viajan por `GET /stream`. */
export type StreamEventType = 'comment' | 'announcement';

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
