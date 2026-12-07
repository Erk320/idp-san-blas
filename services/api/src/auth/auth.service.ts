import { Injectable } from '@nestjs/common';
import { User } from '@prisma/client';
import { Errors, isUniqueViolation } from '../common/app-error';
import { DEFAULT_AVATAR_KEY } from '../common/avatars';
import { RateLimiterService } from '../common/rate-limiter.service';
import { UserDto } from '../common/user.dto';
import { PrismaService } from '../prisma/prisma.service';
import { AuthResponseDto, LoginDto, RegisterDto, ResetConfirmDto } from './auth.dto';
import { normalizeResetCode, RESET_CODE_MAX_ATTEMPTS } from './reset-code';
import { hashPassword, verifyPassword } from './passwords';
import { SessionService } from './session.service';
import { TokenPair, TokensService } from './tokens.service';
import { RealtimeService } from '../realtime/realtime.service';

const LOGIN_LIMIT = 10;
const LOGIN_WINDOW_MS = 15 * 60_000;

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly tokens: TokensService,
    private readonly sessions: SessionService,
    private readonly limiter: RateLimiterService,
    private readonly realtime: RealtimeService,
  ) {}

  async register(dto: RegisterDto): Promise<AuthResponseDto> {
    try {
      const user = await this.prisma.user.create({
        data: {
          username: dto.username,
          displayName: dto.displayName,
          passwordHash: await hashPassword(dto.password),
          avatarKey: dto.avatarKey ?? DEFAULT_AVATAR_KEY,
          // Registro abierto, pero un admin aprueba antes de ver el contenido del equipo.
          status: 'pending',
        },
      });
      this.realtime.emit('users', { action: 'registered', userId: user.id });
      return this.respond(user);
    } catch (err) {
      if (isUniqueViolation(err)) throw Errors.usuarioEnUso();
      throw err;
    }
  }

  async login(dto: LoginDto, ip: string): Promise<AuthResponseDto> {
    // Solo cuentan los intentos fallidos; un inicio correcto reinicia el contador.
    const keys = [`login:user:${dto.username}`, `login:ip:${ip}`];
    const wait = this.limiter.blockedFor(keys, LOGIN_LIMIT, LOGIN_WINDOW_MS);
    if (wait) throw Errors.demasiadosIntentos(wait);

    const user = await this.prisma.user.findUnique({ where: { username: dto.username } });
    const ok = user && !user.deletedAt && (await verifyPassword(user.passwordHash, dto.password));
    if (!ok) {
      this.limiter.record(keys, LOGIN_WINDOW_MS);
      throw Errors.credencialesInvalidas();
    }
    if (user.status === 'disabled') throw Errors.cuentaDeshabilitada();

    this.limiter.reset([keys[0]]);
    return this.respond(user);
  }

  /**
   * "¿Olvidaste tu contraseña?": deja el pedido para que un admin lo vea.
   * La respuesta es siempre la misma, exista o no el ID.
   */
  async requestReset(username: string, ip: string): Promise<void> {
    const keys = [`reset-request:ip:${ip}`];
    const wait = this.limiter.blockedFor(keys, LOGIN_LIMIT, LOGIN_WINDOW_MS);
    if (wait) throw Errors.demasiadosIntentos(wait);
    this.limiter.record(keys, LOGIN_WINDOW_MS);

    const user = await this.prisma.user.findUnique({ where: { username } });
    if (!user || user.deletedAt || user.status === 'disabled' || user.resetRequestedAt) return;
    await this.prisma.user.update({
      where: { id: user.id },
      data: { resetRequestedAt: new Date() },
    });
    this.realtime.emit('users', { action: 'reset_requested', userId: user.id });
  }

  /** Con el código que entregó un admin: nueva contraseña y sesión iniciada. */
  async confirmReset(dto: ResetConfirmDto, ip: string): Promise<AuthResponseDto> {
    const keys = [`reset:user:${dto.username}`, `reset:ip:${ip}`];
    const wait = this.limiter.blockedFor(keys, LOGIN_LIMIT, LOGIN_WINDOW_MS);
    if (wait) throw Errors.demasiadosIntentos(wait);

    const user = await this.prisma.user.findUnique({ where: { username: dto.username } });
    const usable =
      user &&
      !user.deletedAt &&
      user.resetCodeHash &&
      user.resetCodeExpires &&
      user.resetCodeExpires > new Date();
    const ok = usable && (await verifyPassword(user.resetCodeHash!, normalizeResetCode(dto.code)));
    if (!ok) {
      this.limiter.record(keys, LOGIN_WINDOW_MS);
      if (usable) {
        // Tras varios intentos fallidos el código deja de servir.
        const attempts = user.resetCodeAttempts + 1;
        await this.prisma.user.update({
          where: { id: user.id },
          data:
            attempts >= RESET_CODE_MAX_ATTEMPTS
              ? { resetCodeHash: null, resetCodeExpires: null, resetCodeAttempts: 0 }
              : { resetCodeAttempts: attempts },
        });
      }
      throw Errors.codigoInvalido();
    }
    if (user.status === 'disabled') throw Errors.cuentaDeshabilitada();

    const updated = await this.prisma.user.update({
      where: { id: user.id },
      data: {
        passwordHash: await hashPassword(dto.newPassword),
        resetCodeHash: null,
        resetCodeExpires: null,
        resetCodeAttempts: 0,
        resetRequestedAt: null,
        tokenVersion: { increment: 1 },
      },
    });
    this.limiter.reset([keys[0], `login:user:${dto.username}`]);
    this.realtime.emit('users', { action: 'changed', userId: user.id });
    return this.respond(updated);
  }

  /** Rota el par de tokens. Falla si el usuario cambió contraseña, cerró sesión o fue deshabilitado. */
  async refresh(refreshToken: string): Promise<AuthResponseDto> {
    const payload = await this.tokens.verify(refreshToken, 'refresh');
    const user = await this.sessions.resolve(payload);
    return this.respond(user);
  }

  /** Cierra la sesión en todos los dispositivos del usuario. */
  async logout(user: User): Promise<void> {
    await this.prisma.user.update({
      where: { id: user.id },
      data: { tokenVersion: { increment: 1 } },
    });
  }

  async respond(user: User): Promise<AuthResponseDto> {
    const pair: TokenPair = await this.tokens.issue(user);
    return { ...pair, user: UserDto.from(user) };
  }
}
