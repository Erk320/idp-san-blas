import { Injectable } from '@nestjs/common';
import { Prisma, Song, User } from '@prisma/client';
import { AuditService } from '../common/audit.service';
import { Errors } from '../common/app-error';
import { PrismaService } from '../prisma/prisma.service';
import { RealtimeService } from '../realtime/realtime.service';
import { buildSearchText, normalizeForSearch } from './search-text';
import {
  CreateSongDto,
  SongDto,
  SongQueryDto,
  SongSummaryDto,
  TrashedSongDto,
  UpdateSongDto,
} from './songs.dto';

@Injectable()
export class SongsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
    private readonly realtime: RealtimeService,
  ) {}

  /** Avisa en vivo a los teléfonos que hay cambios para sincronizar. */
  private changed<T>(value: T): T {
    this.realtime.emit('sync', { entity: 'song' });
    return value;
  }

  async list(query: SongQueryDto): Promise<SongSummaryDto[]> {
    const where: Prisma.SongWhereInput = { deletedAt: null };
    const q = query.q ? normalizeForSearch(query.q) : '';
    if (q) where.searchText = { contains: q };
    if (query.tag) where.tags = { has: query.tag };
    if (query.key) where.originalKey = query.key;

    const songs = await this.prisma.song.findMany({ where, orderBy: { title: 'asc' } });
    return songs.map(SongSummaryDto.from);
  }

  async get(id: string): Promise<SongDto> {
    return SongDto.fromSong(await this.findActive(id));
  }

  async create(actor: User, dto: CreateSongDto): Promise<SongDto> {
    const result = await this.prisma.$transaction(async (tx) => {
      const song = await tx.song.create({
        data: {
          ...dto,
          searchText: buildSearchText(dto.title, dto.author, dto.content),
          createdById: actor.id,
        },
      });
      await this.audit.log(actor.id, 'song.create', `song:${song.id}`, tx);
      return SongDto.fromSong(song);
    });
    return this.changed(result);
  }

  async update(actor: User, id: string, dto: UpdateSongDto): Promise<SongDto> {
    const current = await this.findActive(id);
    const searchText = buildSearchText(
      dto.title ?? current.title,
      dto.author !== undefined ? dto.author : current.author,
      dto.content ?? current.content,
    );
    const result = await this.prisma.$transaction(async (tx) => {
      const song = await tx.song.update({ where: { id }, data: { ...dto, searchText } });
      await this.audit.log(actor.id, 'song.update', `song:${id}`, tx);
      return SongDto.fromSong(song);
    });
    return this.changed(result);
  }

  /** Borrado suave: la alabanza pasa a la papelera (restaurable desde el panel admin, Fase 6). */
  async remove(actor: User, id: string): Promise<void> {
    await this.findActive(id);
    await this.prisma.$transaction(async (tx) => {
      await tx.song.update({ where: { id }, data: { deletedAt: new Date() } });
      await this.audit.log(actor.id, 'song.delete', `song:${id}`, tx);
    });
    this.changed(null);
  }

  /** Papelera: las quitadas más recientes primero. */
  async trash(): Promise<TrashedSongDto[]> {
    const songs = await this.prisma.song.findMany({
      where: { deletedAt: { not: null } },
      orderBy: { deletedAt: 'desc' },
    });
    return songs.map(TrashedSongDto.from);
  }

  /** Devuelve una alabanza de la papelera a la biblioteca. */
  async restore(actor: User, id: string): Promise<SongDto> {
    const song = await this.prisma.song.findUnique({ where: { id } });
    if (!song || !song.deletedAt) throw Errors.alabanzaNoEncontrada();
    const result = await this.prisma.$transaction(async (tx) => {
      const restored = await tx.song.update({ where: { id }, data: { deletedAt: null } });
      await this.audit.log(actor.id, 'song.restore', `song:${id}`, tx);
      return SongDto.fromSong(restored);
    });
    return this.changed(result);
  }

  private async findActive(id: string): Promise<Song> {
    const song = await this.prisma.song.findUnique({ where: { id } });
    if (!song || song.deletedAt) throw Errors.alabanzaNoEncontrada();
    return song;
  }
}
