import { Injectable } from '@nestjs/common';
import { Prisma, User } from '@prisma/client';
import { AuditService } from '../common/audit.service';
import { Errors } from '../common/app-error';
import { dateToDay, dayToDate } from '../common/dates';
import { PrismaService } from '../prisma/prisma.service';
import { RealtimeService } from '../realtime/realtime.service';
import {
  CreateSetlistDto,
  DuplicateSetlistDto,
  SetlistDto,
  SetlistItemInputDto,
  SetlistSummaryDto,
  UpdateSetlistDto,
} from './setlists.dto';

export const summaryInclude = {
  events: { orderBy: { date: 'asc' }, select: { id: true, date: true, title: true } },
  _count: { select: { items: true } },
} satisfies Prisma.SetlistInclude;

export const fullInclude = {
  ...summaryInclude,
  items: {
    orderBy: { position: 'asc' },
    include: {
      song: { select: { id: true, title: true, author: true, originalKey: true, deletedAt: true } },
    },
  },
} satisfies Prisma.SetlistInclude;

type SummaryRow = Prisma.SetlistGetPayload<{ include: typeof summaryInclude }>;
type FullRow = Prisma.SetlistGetPayload<{ include: typeof fullInclude }>;

function toSummary(s: SummaryRow): SetlistSummaryDto {
  return {
    id: s.id,
    name: s.name,
    source: s.source,
    itemCount: s._count.items,
    events: s.events.map((e) => ({ id: e.id, date: dateToDay(e.date), title: e.title })),
    createdAt: s.createdAt,
    updatedAt: s.updatedAt,
  };
}

export function toFull(s: FullRow): SetlistDto {
  return {
    ...toSummary(s),
    itemCount: s.items.length,
    items: s.items.map((i) => ({
      id: i.id,
      position: i.position,
      keyOverride: i.keyOverride,
      note: i.note,
      song: {
        id: i.song.id,
        title: i.song.title,
        author: i.song.author,
        originalKey: i.song.originalKey,
        deleted: i.song.deletedAt !== null,
      },
    })),
  };
}

@Injectable()
export class SetlistsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
    private readonly realtime: RealtimeService,
  ) {}

  async list(): Promise<SetlistSummaryDto[]> {
    const rows = await this.prisma.setlist.findMany({
      include: summaryInclude,
      orderBy: { createdAt: 'desc' },
    });
    return rows.map(toSummary);
  }

  async get(id: string): Promise<SetlistDto> {
    const row = await this.prisma.setlist.findUnique({ where: { id }, include: fullInclude });
    if (!row) throw Errors.setlistNoEncontrado();
    return toFull(row);
  }

  /** Tras un cambio: lo devuelve y avisa en vivo para sincronizar. */
  private async changed(id: string): Promise<SetlistDto> {
    const setlist = await this.get(id);
    this.realtime.emit('sync', { entity: 'setlist' });
    return setlist;
  }

  /**
   * Desde el calendario (`source = calendar`): con `event` crea el evento de ese día; con
   * `eventId` lo asigna a un evento existente.
   */
  async create(actor: User, dto: CreateSetlistDto): Promise<SetlistDto> {
    const items = dto.items ?? [];
    await this.checkSongs(items);
    if (dto.eventId && !(await this.prisma.calendarEvent.count({ where: { id: dto.eventId } }))) {
      throw Errors.eventoNoEncontrado();
    }
    const fromCalendar = Boolean(dto.event || dto.eventId);
    const id = await this.prisma.$transaction(async (tx) => {
      const setlist = await tx.setlist.create({
        data: {
          name: dto.name,
          source: fromCalendar ? 'calendar' : 'manual',
          createdById: actor.id,
          items: { create: items.map(itemData) },
          events: dto.event
            ? {
                create: {
                  date: dayToDate(dto.event.date),
                  title: dto.event.title,
                  createdById: actor.id,
                },
              }
            : undefined,
        },
      });
      if (dto.eventId) {
        await tx.calendarEvent.update({
          where: { id: dto.eventId },
          data: { setlistId: setlist.id },
        });
      }
      await this.audit.log(actor.id, 'setlist.create', `setlist:${setlist.id}`, tx);
      return setlist.id;
    });
    return this.changed(id);
  }

  async rename(actor: User, id: string, dto: UpdateSetlistDto): Promise<SetlistDto> {
    await this.ensureExists(id);
    await this.prisma.$transaction(async (tx) => {
      await tx.setlist.update({ where: { id }, data: { name: dto.name } });
      await this.audit.log(actor.id, 'setlist.update', `setlist:${id}`, tx);
    });
    return this.changed(id);
  }

  /** Reemplaza las alabanzas del setlist en el orden recibido. */
  async replaceItems(actor: User, id: string, items: SetlistItemInputDto[]): Promise<SetlistDto> {
    await this.ensureExists(id);
    // Las alabanzas que ya estaban pueden quedarse aunque se hayan quitado de la biblioteca.
    const current = await this.prisma.setlistItem.findMany({
      where: { setlistId: id },
      select: { songId: true },
    });
    await this.checkSongs(items, new Set(current.map((i) => i.songId)));
    await this.prisma.$transaction(async (tx) => {
      await tx.setlistItem.deleteMany({ where: { setlistId: id } });
      await tx.setlistItem.createMany({
        data: items.map((item, position) => ({ ...itemData(item, position), setlistId: id })),
      });
      await tx.setlist.update({ where: { id }, data: { updatedAt: new Date() } });
      await this.audit.log(actor.id, 'setlist.items', `setlist:${id}`, tx);
    });
    return this.changed(id);
  }

  /** Copia el setlist (alabanzas y tonos) a otra fecha del calendario. */
  async duplicate(actor: User, id: string, dto: DuplicateSetlistDto): Promise<SetlistDto> {
    const original = await this.get(id);
    const copyId = await this.prisma.$transaction(async (tx) => {
      const copy = await tx.setlist.create({
        data: {
          name: dto.name ?? original.name,
          source: 'calendar',
          createdById: actor.id,
          items: {
            create: original.items.map((i, position) => ({
              songId: i.song.id,
              position,
              keyOverride: i.keyOverride,
              note: i.note,
            })),
          },
          events: {
            create: {
              date: dayToDate(dto.event.date),
              title: dto.event.title,
              createdById: actor.id,
            },
          },
        },
      });
      await this.audit.log(actor.id, 'setlist.duplicate', `setlist:${id}->${copy.id}`, tx);
      return copy.id;
    });
    return this.changed(copyId);
  }

  /** Borra el setlist; los eventos del calendario quedan sin setlist. */
  async remove(actor: User, id: string): Promise<void> {
    await this.ensureExists(id);
    await this.prisma.$transaction(async (tx) => {
      // Sus eventos quedan sin setlist: se marcan como cambiados para la sincronización.
      await tx.calendarEvent.updateMany({ where: { setlistId: id }, data: { setlistId: null } });
      await tx.setlist.delete({ where: { id } });
      await tx.syncDeletion.create({ data: { entity: 'setlist', entityId: id } });
      await this.audit.log(actor.id, 'setlist.delete', `setlist:${id}`, tx);
    });
    this.realtime.emit('sync', { entity: 'setlist' });
  }

  private async ensureExists(id: string): Promise<void> {
    const found = await this.prisma.setlist.count({ where: { id } });
    if (!found) throw Errors.setlistNoEncontrado();
  }

  private async checkSongs(items: SetlistItemInputDto[], allowed = new Set<string>()) {
    const ids = [...new Set(items.map((i) => i.songId))].filter((s) => !allowed.has(s));
    if (!ids.length) return;
    const active = await this.prisma.song.count({ where: { id: { in: ids }, deletedAt: null } });
    if (active !== ids.length) throw Errors.alabanzaNoDisponible();
  }
}

function itemData(item: SetlistItemInputDto, position: number) {
  return {
    songId: item.songId,
    position,
    keyOverride: item.keyOverride ?? null,
    note: item.note ?? null,
  };
}
