import { Injectable } from '@nestjs/common';
import { Prisma, Song, User } from '@prisma/client';
import { AuditService } from '../common/audit.service';
import { Errors } from '../common/app-error';
import { PrismaService } from '../prisma/prisma.service';
import { CreateSongDto, SongDto, SongQueryDto, SongSummaryDto, UpdateSongDto } from './songs.dto';

@Injectable()
export class SongsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  async list(query: SongQueryDto): Promise<SongSummaryDto[]> {
    const where: Prisma.SongWhereInput = { deletedAt: null };
    if (query.q) {
      const contains = { contains: query.q, mode: 'insensitive' as const };
      where.OR = [{ title: contains }, { author: contains }, { content: contains }];
    }
    if (query.tag) where.tags = { has: query.tag };
    if (query.key) where.originalKey = query.key;

    const songs = await this.prisma.song.findMany({ where, orderBy: { title: 'asc' } });
    return songs.map(SongSummaryDto.from);
  }

  async get(id: string): Promise<SongDto> {
    return SongDto.fromSong(await this.findActive(id));
  }

  async create(actor: User, dto: CreateSongDto): Promise<SongDto> {
    return this.prisma.$transaction(async (tx) => {
      const song = await tx.song.create({ data: { ...dto, createdById: actor.id } });
      await this.audit.log(actor.id, 'song.create', `song:${song.id}`, tx);
      return SongDto.fromSong(song);
    });
  }

  async update(actor: User, id: string, dto: UpdateSongDto): Promise<SongDto> {
    await this.findActive(id);
    return this.prisma.$transaction(async (tx) => {
      const song = await tx.song.update({ where: { id }, data: dto });
      await this.audit.log(actor.id, 'song.update', `song:${id}`, tx);
      return SongDto.fromSong(song);
    });
  }

  /** Borrado suave: la alabanza pasa a la papelera (restaurable desde el panel admin, Fase 6). */
  async remove(actor: User, id: string): Promise<void> {
    await this.findActive(id);
    await this.prisma.$transaction(async (tx) => {
      await tx.song.update({ where: { id }, data: { deletedAt: new Date() } });
      await this.audit.log(actor.id, 'song.delete', `song:${id}`, tx);
    });
  }

  private async findActive(id: string): Promise<Song> {
    const song = await this.prisma.song.findUnique({ where: { id } });
    if (!song || song.deletedAt) throw Errors.alabanzaNoEncontrada();
    return song;
  }
}
