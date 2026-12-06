import { Injectable } from '@nestjs/common';
import { Prisma, User } from '@prisma/client';
import { AuditService } from '../common/audit.service';
import { Errors } from '../common/app-error';
import { dateToDay, dayToDate } from '../common/dates';
import { PrismaService } from '../prisma/prisma.service';
import { CalendarEventDto, CalendarQueryDto, CreateEventDto, UpdateEventDto } from './calendar.dto';

const MAX_RANGE_DAYS = 366;
const DAY_MS = 24 * 60 * 60 * 1000;

const include = {
  setlist: { select: { id: true, name: true, _count: { select: { items: true } } } },
} satisfies Prisma.CalendarEventInclude;

type EventRow = Prisma.CalendarEventGetPayload<{ include: typeof include }>;

function toDto(e: EventRow): CalendarEventDto {
  return {
    id: e.id,
    date: dateToDay(e.date),
    title: e.title,
    setlist: e.setlist
      ? { id: e.setlist.id, name: e.setlist.name, itemCount: e.setlist._count.items }
      : null,
  };
}

@Injectable()
export class CalendarService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  async list(query: CalendarQueryDto): Promise<CalendarEventDto[]> {
    const from = dayToDate(query.from);
    const to = dayToDate(query.to);
    const days = (to.getTime() - from.getTime()) / DAY_MS;
    if (days < 0 || days > MAX_RANGE_DAYS) throw Errors.rangoInvalido();
    const rows = await this.prisma.calendarEvent.findMany({
      where: { date: { gte: from, lte: to } },
      include,
      orderBy: [{ date: 'asc' }, { createdAt: 'asc' }],
    });
    return rows.map(toDto);
  }

  async create(actor: User, dto: CreateEventDto): Promise<CalendarEventDto> {
    if (dto.setlistId) await this.ensureSetlist(dto.setlistId);
    return this.prisma.$transaction(async (tx) => {
      const row = await tx.calendarEvent.create({
        data: {
          date: dayToDate(dto.date),
          title: dto.title,
          setlistId: dto.setlistId ?? null,
          createdById: actor.id,
        },
        include,
      });
      await this.audit.log(actor.id, 'event.create', `event:${row.id}`, tx);
      return toDto(row);
    });
  }

  async update(actor: User, id: string, dto: UpdateEventDto): Promise<CalendarEventDto> {
    await this.ensureEvent(id);
    if (dto.setlistId) await this.ensureSetlist(dto.setlistId);
    return this.prisma.$transaction(async (tx) => {
      const row = await tx.calendarEvent.update({
        where: { id },
        data: {
          date: dto.date ? dayToDate(dto.date) : undefined,
          title: dto.title,
          setlistId: dto.setlistId,
        },
        include,
      });
      await this.audit.log(actor.id, 'event.update', `event:${id}`, tx);
      return toDto(row);
    });
  }

  /** Borra el evento; el setlist sigue existiendo en la pestaña Setlists. */
  async remove(actor: User, id: string): Promise<void> {
    await this.ensureEvent(id);
    await this.prisma.$transaction(async (tx) => {
      await tx.calendarEvent.delete({ where: { id } });
      await this.audit.log(actor.id, 'event.delete', `event:${id}`, tx);
    });
  }

  private async ensureEvent(id: string) {
    if (!(await this.prisma.calendarEvent.count({ where: { id } }))) {
      throw Errors.eventoNoEncontrado();
    }
  }

  private async ensureSetlist(id: string) {
    if (!(await this.prisma.setlist.count({ where: { id } }))) throw Errors.setlistNoEncontrado();
  }
}
