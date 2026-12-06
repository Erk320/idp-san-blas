import http from 'http';

export interface SseEvent {
  type: string;
  data: unknown;
}

/** Cliente SSE mínimo para las pruebas: guarda los eventos y permite esperar uno. */
export class SseClient {
  readonly events: SseEvent[] = [];
  private waiters: { match: (e: SseEvent) => boolean; resolve: (e: SseEvent) => void }[] = [];
  private req?: http.ClientRequest;
  status?: number;
  /** El servidor cerró el stream. */
  ended = false;

  open(port: number, token?: string): Promise<void> {
    return new Promise((resolve, reject) => {
      this.req = http.get(
        {
          host: '127.0.0.1',
          port,
          path: '/api/v1/stream',
          headers: token ? { Authorization: `Bearer ${token}` } : {},
        },
        (res) => {
          this.status = res.statusCode;
          res.setEncoding('utf8');
          res.on('end', () => (this.ended = true));
          let buffer = '';
          res.on('data', (chunk: string) => {
            buffer += chunk;
            let end: number;
            while ((end = buffer.indexOf('\n\n')) >= 0) {
              this.parse(buffer.slice(0, end));
              buffer = buffer.slice(end + 2);
            }
          });
          resolve();
        },
      );
      this.req.on('error', (err) => {
        if (!this.status) reject(err);
      });
    });
  }

  private parse(block: string) {
    let type = 'message';
    let data = '';
    for (const line of block.split('\n')) {
      if (line.startsWith('event:')) type = line.slice(6).trim();
      if (line.startsWith('data:')) data += line.slice(5).trim();
    }
    const event = { type, data: data ? JSON.parse(data) : null };
    this.events.push(event);
    this.waiters = this.waiters.filter((w) => {
      if (!w.match(event)) return true;
      w.resolve(event);
      return false;
    });
  }

  waitFor(match: (e: SseEvent) => boolean, ms = 5000): Promise<SseEvent> {
    const found = this.events.find(match);
    if (found) return Promise.resolve(found);
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error('No llegó el evento SSE')), ms);
      this.waiters.push({
        match,
        resolve: (e) => {
          clearTimeout(timer);
          resolve(e);
        },
      });
    });
  }

  close() {
    this.req?.destroy();
  }
}
