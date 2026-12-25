import { HttpException, HttpStatus } from '@nestjs/common';

/** Error de la API con código estable y mensaje en español: `{ code, message }`. */
export class AppError extends HttpException {
  constructor(status: HttpStatus, code: string, message: string) {
    super({ code, message }, status);
  }
}

export const Errors = {
  credencialesInvalidas: () =>
    new AppError(HttpStatus.UNAUTHORIZED, 'CREDENCIALES_INVALIDAS', 'ID o contraseña incorrectos.'),
  sesionInvalida: () =>
    new AppError(
      HttpStatus.UNAUTHORIZED,
      'SESION_INVALIDA',
      'Tu sesión expiró o ya no es válida. Inicia sesión de nuevo.',
    ),
  cuentaDeshabilitada: () =>
    new AppError(
      HttpStatus.FORBIDDEN,
      'CUENTA_DESHABILITADA',
      'Tu cuenta está deshabilitada. Habla con un administrador.',
    ),
  cuentaPendiente: () =>
    new AppError(
      HttpStatus.FORBIDDEN,
      'CUENTA_PENDIENTE',
      'Tu cuenta espera la aprobación de un administrador.',
    ),
  sinPermiso: () =>
    new AppError(HttpStatus.FORBIDDEN, 'SIN_PERMISO', 'No tienes permiso para esta acción.'),
  usuarioEnUso: () =>
    new AppError(HttpStatus.CONFLICT, 'USUARIO_EN_USO', 'Ese ID ya está en uso. Elige otro.'),
  usuarioNoEncontrado: () =>
    new AppError(HttpStatus.NOT_FOUND, 'USUARIO_NO_ENCONTRADO', 'No se encontró el usuario.'),
  alabanzaNoEncontrada: () =>
    new AppError(HttpStatus.NOT_FOUND, 'ALABANZA_NO_ENCONTRADA', 'No se encontró la alabanza.'),
  alabanzaNoDisponible: () =>
    new AppError(
      HttpStatus.BAD_REQUEST,
      'ALABANZA_NO_DISPONIBLE',
      'Alguna alabanza del setlist no existe o fue quitada.',
    ),
  setlistNoEncontrado: () =>
    new AppError(HttpStatus.NOT_FOUND, 'SETLIST_NO_ENCONTRADO', 'No se encontró el setlist.'),
  eventoNoEncontrado: () =>
    new AppError(HttpStatus.NOT_FOUND, 'EVENTO_NO_ENCONTRADO', 'No se encontró el evento.'),
  comentarioNoEncontrado: () =>
    new AppError(HttpStatus.NOT_FOUND, 'COMENTARIO_NO_ENCONTRADO', 'No se encontró el comentario.'),
  comunicadoNoEncontrado: () =>
    new AppError(HttpStatus.NOT_FOUND, 'COMUNICADO_NO_ENCONTRADO', 'No se encontró el comunicado.'),
  conversacionNoEncontrada: () =>
    new AppError(
      HttpStatus.NOT_FOUND,
      'CONVERSACION_NO_ENCONTRADA',
      'No se encontró la conversación.',
    ),
  diaInvalido: () =>
    new AppError(HttpStatus.BAD_REQUEST, 'DIA_INVALIDO', 'Fecha no válida. Formato: AAAA-MM-DD.'),
  rangoInvalido: () =>
    new AppError(
      HttpStatus.BAD_REQUEST,
      'RANGO_INVALIDO',
      'El rango de fechas no es válido (máximo un año).',
    ),
  contrasenaActualIncorrecta: () =>
    new AppError(
      HttpStatus.BAD_REQUEST,
      'CONTRASENA_ACTUAL_INCORRECTA',
      'La contraseña actual no es correcta.',
    ),
  masterPasswordIncorrecta: () =>
    new AppError(
      HttpStatus.FORBIDDEN,
      'MASTER_PASSWORD_INCORRECTA',
      'La Master Password no es correcta.',
    ),
  masterPasswordNoConfigurada: () =>
    new AppError(
      HttpStatus.SERVICE_UNAVAILABLE,
      'MASTER_PASSWORD_NO_CONFIGURADA',
      'La Master Password no está configurada en el servidor.',
    ),
  masterPasswordInvalida: () =>
    new AppError(
      HttpStatus.BAD_REQUEST,
      'MASTER_PASSWORD_INVALIDA',
      'La nueva Master Password no puede ser la inicial.',
    ),
  yaEsAdmin: () =>
    new AppError(HttpStatus.CONFLICT, 'YA_ES_ADMIN', 'Ya tienes el rol de administrador.'),
  ultimoAdmin: () =>
    new AppError(
      HttpStatus.CONFLICT,
      'ULTIMO_ADMIN',
      'La app debe tener al menos un administrador activo.',
    ),
  codigoInvalido: () =>
    new AppError(
      HttpStatus.BAD_REQUEST,
      'CODIGO_INVALIDO',
      'El código no es correcto o ya venció. Pide uno nuevo a un administrador.',
    ),
  demasiadosIntentos: (minutes: number) =>
    new AppError(
      HttpStatus.TOO_MANY_REQUESTS,
      'DEMASIADOS_INTENTOS',
      `Demasiados intentos. Vuelve a probar en ${minutes} min.`,
    ),
};

/** Código de Prisma para violación de restricción única. */
export function isUniqueViolation(err: unknown): boolean {
  return typeof err === 'object' && err !== null && (err as { code?: string }).code === 'P2002';
}
