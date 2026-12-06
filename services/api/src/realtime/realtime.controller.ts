import { Controller, MessageEvent, Sse } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { interval, map, merge, Observable, of } from 'rxjs';
import { RealtimeService } from './realtime.service';

/** Cada 25 s un comentario SSE para que los proxies no corten la conexión inactiva. */
export const PING_MS = 25_000;

@ApiTags('Tiempo real')
@ApiBearerAuth()
@Controller('stream')
export class RealtimeController {
  constructor(private readonly realtime: RealtimeService) {}

  /**
   * Eventos en vivo (SSE): `ready` al conectar, `comment` y `announcement` cuando cambian,
   * y `ping` periódico. Si se corta, el cliente reconecta con espera exponencial.
   */
  @Sse()
  @ApiOkResponse({ description: 'text/event-stream' })
  stream(): Observable<MessageEvent> {
    return merge(
      of<MessageEvent>({ type: 'ready', data: {} }),
      this.realtime.events.pipe(map((e): MessageEvent => ({ type: e.type, data: e.data }))),
      interval(PING_MS).pipe(map((): MessageEvent => ({ type: 'ping', data: {} }))),
    );
  }
}
