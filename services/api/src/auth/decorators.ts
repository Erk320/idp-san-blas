import { createParamDecorator, ExecutionContext, SetMetadata } from '@nestjs/common';
import { Role, User } from '@prisma/client';

export const IS_PUBLIC_KEY = 'isPublic';
/** Marca una ruta como accesible sin sesión. */
export const Public = () => SetMetadata(IS_PUBLIC_KEY, true);

export const ROLES_KEY = 'roles';
/** Restringe una ruta a ciertos roles (además de requerir sesión). */
export const Roles = (...roles: Role[]) => SetMetadata(ROLES_KEY, roles);

/** Usuario autenticado de la petición (cargado de la base por el guard). */
export const CurrentUser = createParamDecorator(
  (_data: unknown, ctx: ExecutionContext): User => ctx.switchToHttp().getRequest().user,
);

/** IP del cliente (respeta `trust proxy` en Render). */
export const ClientIp = createParamDecorator(
  (_data: unknown, ctx: ExecutionContext): string => ctx.switchToHttp().getRequest().ip ?? '',
);
