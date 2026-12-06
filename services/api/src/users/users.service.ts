import { Injectable } from '@nestjs/common';
import { Prisma, User, UserStatus } from '@prisma/client';
import { AuditService } from '../common/audit.service';
import { Errors } from '../common/app-error';
import { UserDto } from '../common/user.dto';
import { PrismaService } from '../prisma/prisma.service';
import { RealtimeService } from '../realtime/realtime.service';

type Tx = Prisma.TransactionClient;

@Injectable()
export class UsersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
    private readonly realtime: RealtimeService,
  ) {}

  /** Pendientes de aprobación primero; luego por nombre. */
  async list(): Promise<UserDto[]> {
    const users = await this.prisma.user.findMany({
      where: { deletedAt: null },
      orderBy: { displayName: 'asc' },
    });
    const pending = users.filter((u) => u.status === 'pending');
    return [...pending, ...users.filter((u) => u.status !== 'pending')].map(UserDto.from);
  }

  /** Aprueba (pendiente → activo), habilita o deshabilita. */
  async setStatus(actor: User, id: string, status: UserStatus): Promise<UserDto> {
    const user = await this.prisma.$transaction(async (tx) => {
      const target = await this.findActive(tx, id);
      if (target.status === status) return UserDto.from(target);
      if (status === 'disabled') await this.ensureAnotherAdmin(tx, target);

      const updated = await tx.user.update({
        where: { id },
        data: {
          status,
          // Deshabilitar corta todas sus sesiones de inmediato.
          ...(status === 'disabled' ? { tokenVersion: { increment: 1 } } : {}),
        },
      });
      const action =
        status === 'disabled'
          ? 'user.disable'
          : target.status === 'pending'
            ? 'user.approve'
            : 'user.enable';
      await this.audit.log(actor.id, action, `user:${id}`, tx);
      return UserDto.from(updated);
    });
    this.sessionChanged(id);
    return user;
  }

  /**
   * Avisa en vivo al usuario que su cuenta cambió: la app revalida su sesión al instante
   * (deshabilitado o eliminado → sale; aprobado o sin admin → se actualiza).
   */
  private sessionChanged(userId: string) {
    this.realtime.emit('session', { userId });
    this.realtime.emit('users', { action: 'changed', userId });
  }

  async removeAdmin(actor: User, id: string): Promise<UserDto> {
    const user = await this.prisma.$transaction(async (tx) => {
      const target = await this.findActive(tx, id);
      if (target.role === 'user') return UserDto.from(target);
      await this.ensureAnotherAdmin(tx, target);
      const updated = await tx.user.update({ where: { id }, data: { role: 'user' } });
      await this.audit.log(actor.id, 'user.demote', `user:${id}`, tx);
      return UserDto.from(updated);
    });
    this.sessionChanged(id);
    return user;
  }

  /**
   * Borrado suave: se conserva la fila para que sus comentarios digan "Usuario eliminado".
   * Se libera su ID (username) para que otra persona pueda usarlo.
   */
  async remove(actor: User, id: string): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      const target = await this.findActive(tx, id);
      await this.ensureAnotherAdmin(tx, target);
      await tx.user.update({
        where: { id },
        data: {
          deletedAt: new Date(),
          status: 'disabled',
          username: `eliminado_${id}`,
          tokenVersion: { increment: 1 },
        },
      });
      await this.audit.log(actor.id, 'user.delete', `user:${id}`, tx);
    });
    this.sessionChanged(id);
  }

  private async findActive(tx: Tx, id: string): Promise<User> {
    const user = await tx.user.findUnique({ where: { id } });
    if (!user || user.deletedAt) throw Errors.usuarioNoEncontrado();
    return user;
  }

  /** Nunca puede quedar la app sin al menos un admin activo. */
  private async ensureAnotherAdmin(tx: Tx, target: User): Promise<void> {
    if (target.role !== 'admin' || target.status !== 'active') return;
    const others = await tx.user.count({
      where: { role: 'admin', status: 'active', deletedAt: null, id: { not: target.id } },
    });
    if (others === 0) throw Errors.ultimoAdmin();
  }
}
