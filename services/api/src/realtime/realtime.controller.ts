import { Controller, MessageEvent, Sse } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { User } from '@prisma/client';
import { filter, interval, map, merge, Observable, of, takeWhile } from 'rxjs';
import { AllowPending, CurrentUser } from '../auth/decorators';
import { RealtimeService, StreamEvent } from './realtime.service';

/** Cada 25 s un evento `ping` para que los proxies no corten la conexión inactiva. */
export const PING_MS = 25_000;

/** ¿Este evento le corresponde a [user]? */
export function visibleTo(user: User, event: StreamEvent): boolean {
  if (event.type === 'session') return (event.data as { userId?: string }).userId === user.id;
  if (user.status !== 'active') return false;
  if (event.type === 'users') return user.role === 'admin';
  return true;
}

@ApiTags('Tiempo real')
@ApiBearerAuth()
@Controller('stream')
export class RealtimeController {
  constructor(private readonly realtime: RealtimeService) {}

  /**
   * Eventos en vivo (SSE): `ready` al conectar, `comment`, `announcement`, `users` (admins)
   * y `session` (cuando cambia la cuenta propia; después se cierra el stream para que la app
   * revalide y reconecte con sus permisos nuevos). `ping` periódico.
   * Las cuentas pendientes solo reciben su `session` (se enteran al ser aprobadas).
   */
  @Sse()
  @AllowPending()
  @ApiOkResponse({ description: 'text/event-stream' })
  stream(@CurrentUser() user: User): Observable<MessageEvent> {
    const events = this.realtime.events.pipe(
      filter((e) => visibleTo(user, e)),
      map((e): MessageEvent => ({ type: e.type, data: e.data })),
    );
    return merge(
      of<MessageEvent>({ type: 'ready', data: {} }),
      events,
      interval(PING_MS).pipe(map((): MessageEvent => ({ type: 'ping', data: {} }))),
      // Tras el aviso de `session` (solo llega el propio) se cierra el stream.
    ).pipe(takeWhile((e) => e.type !== 'session', true));
  }
}
