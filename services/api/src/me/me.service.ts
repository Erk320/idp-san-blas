import { Injectable } from '@nestjs/common';
import { User } from '@prisma/client';
import { AuthResponseDto } from '../auth/auth.dto';
import { AuthService } from '../auth/auth.service';
import { hashPassword, verifyPassword } from '../auth/passwords';
import { MasterPasswordService } from '../admin/master-password.service';
import { AuditService } from '../common/audit.service';
import { Errors, isUniqueViolation } from '../common/app-error';
import { RateLimiterService } from '../common/rate-limiter.service';
import { UserDto } from '../common/user.dto';
import { PrismaService } from '../prisma/prisma.service';
import { ChangePasswordDto, ElevateResponseDto, MeResponseDto, UpdateMeDto } from './me.dto';

const ELEVATE_LIMIT = 5;
const ELEVATE_WINDOW_MS = 15 * 60_000;

@Injectable()
export class MeService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly auth: AuthService,
    private readonly master: MasterPasswordService,
    private readonly audit: AuditService,
    private readonly limiter: RateLimiterService,
  ) {}

  async get(user: User): Promise<MeResponseDto> {
    const dto: MeResponseDto = UserDto.from(user);
    if (user.role === 'admin') dto.mustChangeMasterPassword = await this.master.mustChange();
    return dto;
  }

  async update(user: User, dto: UpdateMeDto): Promise<UserDto> {
    try {
      const updated = await this.prisma.user.update({ where: { id: user.id }, data: dto });
      return UserDto.from(updated);
    } catch (err) {
      if (isUniqueViolation(err)) throw Errors.usuarioEnUso();
      throw err;
    }
  }

  /** Cambia la contraseña, invalida las demás sesiones y devuelve tokens nuevos para este teléfono. */
  async changePassword(user: User, dto: ChangePasswordDto): Promise<AuthResponseDto> {
    if (!(await verifyPassword(user.passwordHash, dto.currentPassword))) {
      throw Errors.contrasenaActualIncorrecta();
    }
    const updated = await this.prisma.user.update({
      where: { id: user.id },
      data: {
        passwordHash: await hashPassword(dto.newPassword),
        tokenVersion: { increment: 1 },
      },
    });
    return this.auth.respond(updated);
  }

  /**
   * Eleva a admin con la Master Password. Límite: 5 intentos cada 15 min por usuario y por IP.
   * Una cuenta pendiente queda aprobada: así entra el primer usuario de la app.
   */
  async elevate(user: User, masterPassword: string, ip: string): Promise<ElevateResponseDto> {
    if (user.role === 'admin') throw Errors.yaEsAdmin();

    const keys = [`elevate:user:${user.id}`, `elevate:ip:${ip}`];
    const wait = this.limiter.blockedFor(keys, ELEVATE_LIMIT, ELEVATE_WINDOW_MS);
    if (wait) throw Errors.demasiadosIntentos(wait);
    this.limiter.record(keys, ELEVATE_WINDOW_MS);

    if (!(await this.master.verify(masterPassword))) throw Errors.masterPasswordIncorrecta();

    const updated = await this.prisma.$transaction(async (tx) => {
      const u = await tx.user.update({
        where: { id: user.id },
        data: { role: 'admin', status: 'active' },
      });
      await this.audit.log(user.id, 'user.elevate', `user:${user.id}`, tx);
      return u;
    });
    return {
      user: UserDto.from(updated),
      mustChangeMasterPassword: await this.master.mustChange(),
    };
  }
}
