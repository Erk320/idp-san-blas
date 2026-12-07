import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

export type AuditAction =
  | 'user.elevate'
  | 'user.approve'
  | 'user.disable'
  | 'user.enable'
  | 'user.demote'
  | 'user.delete'
  | 'user.password_reset'
  | 'master_password.change'
  | 'song.create'
  | 'song.update'
  | 'song.delete'
  | 'song.restore'
  | 'setlist.create'
  | 'setlist.update'
  | 'setlist.items'
  | 'setlist.duplicate'
  | 'setlist.delete'
  | 'event.create'
  | 'event.update'
  | 'event.delete'
  | 'comment.delete'
  | 'announcement.create';

@Injectable()
export class AuditService {
  constructor(private readonly prisma: PrismaService) {}

  log(
    actorId: string,
    action: AuditAction,
    target?: string,
    tx: Prisma.TransactionClient = this.prisma,
  ) {
    return tx.auditLog.create({ data: { actorId, action, target } });
  }
}
