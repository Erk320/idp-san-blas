import { CanActivate, ExecutionContext, Injectable } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { Role, User } from '@prisma/client';
import { Request } from 'express';
import { Errors } from '../common/app-error';
import { ALLOW_PENDING_KEY, IS_PUBLIC_KEY, ROLES_KEY } from './decorators';
import { SessionService } from './session.service';
import { TokensService } from './tokens.service';

type AuthedRequest = Request & { user?: User };

/** Guard global: toda ruta requiere `Authorization: Bearer <access>` salvo las @Public(). */
@Injectable()
export class JwtAuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly tokens: TokensService,
    private readonly sessions: SessionService,
  ) {}

  async canActivate(ctx: ExecutionContext): Promise<boolean> {
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC_KEY, [
      ctx.getHandler(),
      ctx.getClass(),
    ]);
    if (isPublic) return true;

    const req = ctx.switchToHttp().getRequest<AuthedRequest>();
    const [scheme, token] = (req.headers.authorization ?? '').split(' ');
    if (scheme !== 'Bearer' || !token) throw Errors.sesionInvalida();

    const payload = await this.tokens.verify(token, 'access');
    const user = await this.sessions.resolve(payload);
    if (user.status === 'pending') {
      const allowed = this.reflector.getAllAndOverride<boolean>(ALLOW_PENDING_KEY, [
        ctx.getHandler(),
        ctx.getClass(),
      ]);
      if (!allowed) throw Errors.cuentaPendiente();
    }
    req.user = user;
    return true;
  }
}

/** Guard global de roles: solo actúa en rutas con @Roles(...). */
@Injectable()
export class RolesGuard implements CanActivate {
  constructor(private readonly reflector: Reflector) {}

  canActivate(ctx: ExecutionContext): boolean {
    const roles = this.reflector.getAllAndOverride<Role[] | undefined>(ROLES_KEY, [
      ctx.getHandler(),
      ctx.getClass(),
    ]);
    if (!roles?.length) return true;
    const user = ctx.switchToHttp().getRequest<AuthedRequest>().user;
    if (!user || !roles.includes(user.role)) throw Errors.sinPermiso();
    return true;
  }
}
