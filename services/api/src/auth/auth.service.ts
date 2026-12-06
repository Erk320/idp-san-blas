import { Injectable } from '@nestjs/common';
import { User } from '@prisma/client';
import { Errors, isUniqueViolation } from '../common/app-error';
import { DEFAULT_AVATAR_KEY } from '../common/avatars';
import { RateLimiterService } from '../common/rate-limiter.service';
import { UserDto } from '../common/user.dto';
import { PrismaService } from '../prisma/prisma.service';
import { AuthResponseDto, LoginDto, RegisterDto } from './auth.dto';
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
