import { Injectable } from '@nestjs/common';
import { Prisma, User, UserStatus } from '@prisma/client';
import { AuditService } from '../common/audit.service';
import { Errors } from '../common/app-error';
import { UserDto } from '../common/user.dto';
import { PrismaService } from '../prisma/prisma.service';

type Tx = Prisma.TransactionClient;

@Injectable()
export class UsersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  async list(): Promise<UserDto[]> {
    const users = await this.prisma.user.findMany({
      where: { deletedAt: null },
      orderBy: { displayName: 'asc' },
    });
    return users.map(UserDto.from);
  }

  async setStatus(actor: User, id: string, status: UserStatus): Promise<UserDto> {
    return this.prisma.$transaction(async (tx) => {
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
      await this.audit.log(
        actor.id,
        status === 'disabled' ? 'user.disable' : 'user.enable',
        `user:${id}`,
        tx,
      );
      return UserDto.from(updated);
    });
  }

  async removeAdmin(actor: User, id: string): Promise<UserDto> {
    return this.prisma.$transaction(async (tx) => {
      const target = await this.findActive(tx, id);
      if (target.role === 'user') return UserDto.from(target);
      await this.ensureAnotherAdmin(tx, target);
      const updated = await tx.user.update({ where: { id }, data: { role: 'user' } });
      await this.audit.log(actor.id, 'user.demote', `user:${id}`, tx);
      return UserDto.from(updated);
    });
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
