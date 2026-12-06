import { Injectable } from '@nestjs/common';
import { User } from '@prisma/client';
import { Errors } from '../common/app-error';
import { PrismaService } from '../prisma/prisma.service';
import { TokenPayload } from './tokens.service';

/**
 * Valida que el usuario de un token siga existiendo, no deshabilitado y con la misma
 * `token_version`. Así, deshabilitar o cambiar contraseña corta la sesión al instante.
 * Las cuentas pendientes pasan: el guard decide qué rutas pueden usar.
 */
@Injectable()
export class SessionService {
  constructor(private readonly prisma: PrismaService) {}

  async resolve(payload: TokenPayload): Promise<User> {
    const user = await this.prisma.user.findUnique({ where: { id: payload.sub } });
    if (!user || user.deletedAt || user.tokenVersion !== payload.ver) {
      throw Errors.sesionInvalida();
    }
    if (user.status === 'disabled') throw Errors.cuentaDeshabilitada();
    return user;
  }
}
