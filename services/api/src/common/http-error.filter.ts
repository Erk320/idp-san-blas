import {
  ArgumentsHost,
  Catch,
  ExceptionFilter,
  HttpException,
  HttpStatus,
  Logger,
} from '@nestjs/common';
import { Response } from 'express';

const DEFAULT_MESSAGES: Record<number, { code: string; message: string }> = {
  400: { code: 'SOLICITUD_INVALIDA', message: 'La solicitud no es válida.' },
  401: { code: 'NO_AUTENTICADO', message: 'Debes iniciar sesión.' },
  403: { code: 'SIN_PERMISO', message: 'No tienes permiso para esta acción.' },
  404: { code: 'NO_ENCONTRADO', message: 'No se encontró el recurso.' },
  409: { code: 'CONFLICTO', message: 'El recurso ya existe o está en conflicto.' },
  429: { code: 'DEMASIADOS_INTENTOS', message: 'Demasiados intentos. Espera un momento.' },
  500: { code: 'ERROR_INTERNO', message: 'Ocurrió un error inesperado.' },
};

/** Todas las respuestas de error usan el formato `{ code, message }` en español. */
@Catch()
export class HttpErrorFilter implements ExceptionFilter {
  private readonly logger = new Logger(HttpErrorFilter.name);

  catch(exception: unknown, host: ArgumentsHost): void {
    const res = host.switchToHttp().getResponse<Response>();

    if (!(exception instanceof HttpException)) {
      this.logger.error(exception);
      res.status(HttpStatus.INTERNAL_SERVER_ERROR).json(DEFAULT_MESSAGES[500]);
      return;
    }

    const status = exception.getStatus();
    const fallback = DEFAULT_MESSAGES[status] ?? DEFAULT_MESSAGES[500];
    const body = exception.getResponse();

    let code = fallback.code;
    let message = fallback.message;
    if (typeof body === 'object' && body !== null) {
      const b = body as { code?: string; message?: string | string[] };
      // Los errores propios ya traen { code, message }; los de validación traen un arreglo.
      if (b.code) code = b.code;
      if (b.code && typeof b.message === 'string') message = b.message;
      else if (Array.isArray(b.message)) message = b.message.join('; ');
    }

    res.status(status).json({ code, message });
  }
}
