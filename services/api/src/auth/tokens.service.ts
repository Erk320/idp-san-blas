import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { User } from '@prisma/client';
import { Errors } from '../common/app-error';

export const ACCESS_TTL_SECONDS = 15 * 60; // 15 min
export const REFRESH_TTL_SECONDS = 30 * 24 * 60 * 60; // 30 días

type TokenType = 'access' | 'refresh';

export interface TokenPayload {
  sub: string;
  ver: number;
  typ: TokenType;
}

export interface TokenPair {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
}

@Injectable()
export class TokensService {
  private readonly secrets: Record<TokenType, string>;

  constructor(
    private readonly jwt: JwtService,
    config: ConfigService,
  ) {
    const isProd = config.get('NODE_ENV') === 'production';
    const access = config.get<string>('JWT_SECRET');
    const refresh = config.get<string>('JWT_REFRESH_SECRET');
    if (isProd && (!access || !refresh)) {
      throw new Error('JWT_SECRET y JWT_REFRESH_SECRET son obligatorios en producción.');
    }
    this.secrets = {
      access: access || 'dev-access-secret',
      refresh: refresh || 'dev-refresh-secret',
    };
  }

  async issue(user: User): Promise<TokenPair> {
    const [accessToken, refreshToken] = await Promise.all([
      this.sign(user, 'access', ACCESS_TTL_SECONDS),
      this.sign(user, 'refresh', REFRESH_TTL_SECONDS),
    ]);
    return { accessToken, refreshToken, expiresIn: ACCESS_TTL_SECONDS };
  }

  /** Verifica firma, expiración y tipo. Lanza SESION_INVALIDA si algo falla. */
  async verify(token: string, typ: TokenType): Promise<TokenPayload> {
    try {
      const payload = await this.jwt.verifyAsync<TokenPayload>(token, {
        secret: this.secrets[typ],
      });
      if (payload.typ !== typ || !payload.sub) throw new Error('tipo inválido');
      return payload;
    } catch {
      throw Errors.sesionInvalida();
    }
  }

  private sign(user: User, typ: TokenType, ttl: number): Promise<string> {
    const payload: TokenPayload = { sub: user.id, ver: user.tokenVersion, typ };
    return this.jwt.signAsync(payload, { secret: this.secrets[typ], expiresIn: ttl });
  }
}
