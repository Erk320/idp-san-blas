import { Injectable } from '@nestjs/common';
import { CommentTarget, Prisma, User } from '@prisma/client';
import { AuditService } from '../common/audit.service';
import { Errors, isUniqueViolation } from '../common/app-error';
import { DEFAULT_AVATAR_KEY } from '../common/avatars';
import { isValidDay } from '../common/dates';
import { PrismaService } from '../prisma/prisma.service';
import { RealtimeService } from '../realtime/realtime.service';
import {
  CommentDto,
  CommentEventDto,
  CommentPageDto,
  CommentsQueryDto,
  CommentTargetDto,
  CommentUnreadDto,
  CreateCommentDto,
  DEFAULT_PAGE,
  UpdateCommentDto,
  TEAM_CHAT_ID,
} from './comments.dto';

const UUID_REGEX = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const include = {
  user: {
    select: { id: true, username: true, displayName: true, avatarKey: true, deletedAt: true },
  },
} satisfies Prisma.CommentInclude;

type CommentRow = Prisma.CommentGetPayload<{ include: typeof include }>;

export function toCommentDto(c: CommentRow): CommentDto {
  const deleted = c.user.deletedAt !== null;
  return {
    id: c.id,
    targetType: c.targetType,
    targetId: c.targetId,
    body: c.body,
    clientId: c.clientId,
    createdAt: c.createdAt,
    editedAt: c.editedAt,
    author: deleted
      ? {
          id: c.user.id,
          username: null,
          displayName: 'Usuario eliminado',
          avatarKey: DEFAULT_AVATAR_KEY,
          deleted: true,
        }
      : {
          id: c.user.id,
          username: c.user.username,
          displayName: c.user.displayName,
          avatarKey: c.user.avatarKey,
          deleted: false,
        },
  };
}

@Injectable()
export class CommentsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
    private readonly realtime: RealtimeService,
  ) {}

  /**
   * Conversaciones de un tipo con comentarios de otros sin leer (solo las que tienen alguno).
   * Sin marca de lectura, cuentan todos los comentarios de otros.
   */
  async unread(user: User, targetType: CommentTarget): Promise<CommentUnreadDto[]> {
    return this.prisma.$queryRaw<CommentUnreadDto[]>`
      SELECT c.target_id AS "targetId", COUNT(*)::int AS "count"
      FROM comments c
      LEFT JOIN comment_reads r
        ON r.user_id = ${user.id}::uuid
       AND r.target_type = c.target_type
       AND r.target_id = c.target_id
      WHERE c.target_type = ${targetType}::"CommentTarget"
        AND c.deleted_at IS NULL
        AND c.user_id <> ${user.id}::uuid
        AND (r.last_read_at IS NULL OR c.created_at > r.last_read_at)
      GROUP BY c.target_id
      ORDER BY c.target_id`;
  }

  /** Marca la conversación como leída hasta ahora. */
  async markRead(user: User, target: CommentTargetDto): Promise<void> {
    await this.checkTarget(target, false);
    const lastReadAt = new Date();
    await this.prisma.commentRead.upsert({
      where: {
        userId_targetType_targetId: {
          userId: user.id,
          targetType: target.targetType,
          targetId: target.targetId,
        },
      },
      create: { userId: user.id, ...target, lastReadAt },
      update: { lastReadAt },
    });
  }

  /** Página de comentarios, del más nuevo al más antiguo. */
  async list(query: CommentsQueryDto): Promise<CommentPageDto> {
    await this.checkTarget(query, false);
    const limit = query.limit ?? DEFAULT_PAGE;
    const where: Prisma.CommentWhereInput = {
      targetType: query.targetType,
      targetId: query.targetId,
      deletedAt: null,
    };
    if (query.cursor) {
      const cursor = await this.prisma.comment.findUnique({ where: { id: query.cursor } });
      if (!cursor) throw Errors.comentarioNoEncontrado();
      where.OR = [
        { createdAt: { lt: cursor.createdAt } },
        { createdAt: cursor.createdAt, id: { lt: cursor.id } },
      ];
    }
    const rows = await this.prisma.comment.findMany({
      where,
      include,
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      take: limit + 1,
    });
    const page = rows.slice(0, limit);
    return {
      items: page.map(toCommentDto),
      nextCursor: rows.length > limit ? page[page.length - 1].id : null,
    };
  }

  async create(actor: User, dto: CreateCommentDto): Promise<CommentDto> {
    await this.checkTarget(dto, true);
    if (dto.clientId) {
      const existing = await this.findByClientId(actor.id, dto.clientId);
      if (existing) return existing;
    }
    let row: CommentRow;
    try {
      row = await this.prisma.comment.create({
        data: {
          targetType: dto.targetType,
          targetId: dto.targetId,
          body: dto.body,
          userId: actor.id,
          clientId: dto.clientId ?? null,
        },
        include,
      });
    } catch (err) {
      // Dos reenvíos simultáneos del mismo comentario: gana el primero.
      if (dto.clientId && isUniqueViolation(err)) {
        const existing = await this.findByClientId(actor.id, dto.clientId);
        if (existing) return existing;
      }
      throw err;
    }
    const comment = toCommentDto(row);
    this.publish('created', comment);
    return comment;
  }

  /** Solo el autor edita su comentario. */
  async update(actor: User, id: string, dto: UpdateCommentDto): Promise<CommentDto> {
    const current = await this.find(id);
    if (current.userId !== actor.id) throw Errors.sinPermiso();
    const row = await this.prisma.comment.update({
      where: { id },
      data: { body: dto.body, editedAt: new Date() },
      include,
    });
    const comment = toCommentDto(row);
    this.publish('updated', comment);
    return comment;
  }

  /** El autor borra el suyo; un admin puede borrar cualquiera (queda en la auditoría). */
  async remove(actor: User, id: string): Promise<void> {
    const current = await this.find(id);
    const own = current.userId === actor.id;
    if (!own && actor.role !== 'admin') throw Errors.sinPermiso();
    const row = await this.prisma.$transaction(async (tx) => {
      const deleted = await tx.comment.update({
        where: { id },
        data: { deletedAt: new Date() },
        include,
      });
      if (!own) await this.audit.log(actor.id, 'comment.delete', `comment:${id}`, tx);
      return deleted;
    });
    this.publish('deleted', toCommentDto(row));
  }

  private publish(action: CommentEventDto['action'], comment: CommentDto) {
    const event: CommentEventDto = { action, comment };
    this.realtime.emit('comment', event);
  }

  private async find(id: string) {
    const row = await this.prisma.comment.findUnique({ where: { id } });
    if (!row || row.deletedAt) throw Errors.comentarioNoEncontrado();
    return row;
  }

  private async findByClientId(userId: string, clientId: string): Promise<CommentDto | null> {
    const row = await this.prisma.comment.findUnique({
      where: { userId_clientId: { userId, clientId } },
      include,
    });
    return row && !row.deletedAt ? toCommentDto(row) : null;
  }

  /** La conversación debe existir; para escribir, la alabanza no puede estar en la papelera. */
  private async checkTarget(target: CommentTargetDto, writing: boolean): Promise<void> {
    const { targetType, targetId } = target;
    if (targetType === 'team') {
      if (targetId !== TEAM_CHAT_ID) throw Errors.conversacionNoEncontrada();
      return;
    }
    if (targetType === 'day') {
      if (!isValidDay(targetId)) throw Errors.diaInvalido();
      return;
    }
    if (targetType === 'song') {
      const song = UUID_REGEX.test(targetId)
        ? await this.prisma.song.findUnique({ where: { id: targetId } })
        : null;
      if (!song || (writing && song.deletedAt)) throw Errors.alabanzaNoEncontrada();
      return;
    }
    const found = UUID_REGEX.test(targetId)
      ? await this.prisma.setlist.count({ where: { id: targetId } })
      : 0;
    if (!found) throw Errors.setlistNoEncontrado();
  }
}
