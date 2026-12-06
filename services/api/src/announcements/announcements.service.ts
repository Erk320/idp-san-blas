import { Injectable } from '@nestjs/common';
import { Prisma, User } from '@prisma/client';
import { AuditService } from '../common/audit.service';
import { Errors } from '../common/app-error';
import { DEFAULT_AVATAR_KEY } from '../common/avatars';
import { PrismaService } from '../prisma/prisma.service';
import { RealtimeService } from '../realtime/realtime.service';
import {
  AnnouncementDto,
  CreateAnnouncementDto,
  MAX_ANNOUNCEMENTS,
  UnreadCountDto,
} from './announcements.dto';

const include = (userId: string) =>
  ({
    createdBy: { select: { id: true, displayName: true, avatarKey: true, deletedAt: true } },
    reads: { where: { userId }, select: { userId: true } },
  }) satisfies Prisma.AnnouncementInclude;

type Row = Prisma.AnnouncementGetPayload<{ include: ReturnType<typeof include> }>;

function toDto(a: Row): AnnouncementDto {
  const author = a.createdBy;
  return {
    id: a.id,
    title: a.title,
    body: a.body,
    pinned: a.pinned,
    createdAt: a.createdAt,
    author: author
      ? author.deletedAt
        ? { id: author.id, displayName: 'Usuario eliminado', avatarKey: DEFAULT_AVATAR_KEY }
        : { id: author.id, displayName: author.displayName, avatarKey: author.avatarKey }
      : null,
    read: a.reads.length > 0,
  };
}

@Injectable()
export class AnnouncementsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
    private readonly realtime: RealtimeService,
  ) {}

  /** Fijados primero; luego del más nuevo al más antiguo (los últimos 100). */
  async list(user: User): Promise<AnnouncementDto[]> {
    const rows = await this.prisma.announcement.findMany({
      include: include(user.id),
      orderBy: [{ pinned: 'desc' }, { createdAt: 'desc' }],
      take: MAX_ANNOUNCEMENTS,
    });
    return rows.map(toDto);
  }

  async unreadCount(user: User): Promise<UnreadCountDto> {
    const count = await this.prisma.announcement.count({
      where: { reads: { none: { userId: user.id } } },
    });
    return { count };
  }

  /** Publica; para el autor queda como leído. Avisa en vivo a los demás. */
  async create(actor: User, dto: CreateAnnouncementDto): Promise<AnnouncementDto> {
    const row = await this.prisma.$transaction(async (tx) => {
      const created = await tx.announcement.create({
        data: {
          title: dto.title,
          body: dto.body,
          pinned: dto.pinned ?? false,
          createdById: actor.id,
          reads: { create: { userId: actor.id } },
        },
        include: include(actor.id),
      });
      await this.audit.log(actor.id, 'announcement.create', `announcement:${created.id}`, tx);
      return created;
    });
    const dtoOut = toDto(row);
    this.realtime.emit('announcement', { action: 'created', id: dtoOut.id });
    return dtoOut;
  }

  /** Marca como leído (idempotente). */
  async markRead(user: User, id: string): Promise<void> {
    const found = await this.prisma.announcement.count({ where: { id } });
    if (!found) throw Errors.comunicadoNoEncontrado();
    await this.prisma.announcementRead.upsert({
      where: { userId_announcementId: { userId: user.id, announcementId: id } },
      create: { userId: user.id, announcementId: id },
      update: {},
    });
  }
}
