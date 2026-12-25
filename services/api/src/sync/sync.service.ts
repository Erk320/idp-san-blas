import { Injectable } from '@nestjs/common';
import { eventInclude, toEventDto } from '../calendar/calendar.service';
import { PrismaService } from '../prisma/prisma.service';
import { fullInclude, toFull } from '../setlists/setlists.service';
import { SongDto } from '../songs/songs.dto';
import { SyncResponseDto } from './sync.dto';

/** Margen para cambios que se confirmaron justo mientras se respondía la anterior. */
const OVERLAP_MS = 5_000;

@Injectable()
export class SyncService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Caché del teléfono: alabanzas, setlists y eventos del calendario.
   * Sin `since` envía todo (sin las alabanzas de la papelera); con `since`, solo lo que cambió
   * desde entonces, más los ids de lo borrado.
   */
  async sync(since?: Date): Promise<SyncResponseDto> {
    const serverTime = new Date();
    const after = since ? new Date(since.getTime() - OVERLAP_MS) : undefined;
    const changed = after ? { updatedAt: { gt: after } } : {};

    const [songs, setlists, events, deletions] = await Promise.all([
      this.prisma.song.findMany({
        where: after ? changed : { deletedAt: null },
        orderBy: { title: 'asc' },
      }),
      this.prisma.setlist.findMany({ where: changed, include: fullInclude }),
      this.prisma.calendarEvent.findMany({
        where: changed,
        include: eventInclude,
        orderBy: [{ date: 'asc' }, { createdAt: 'asc' }],
      }),
      after
        ? this.prisma.syncDeletion.findMany({ where: { deletedAt: { gt: after } } })
        : Promise.resolve([]),
    ]);

    const deletedOf = (entity: string) =>
      deletions.filter((d) => d.entity === entity).map((d) => d.entityId);
    return {
      serverTime,
      full: !after,
      songs: songs.filter((s) => !s.deletedAt).map(SongDto.fromSong),
      deletedSongIds: songs.filter((s) => s.deletedAt).map((s) => s.id),
      setlists: setlists.map(toFull),
      deletedSetlistIds: deletedOf('setlist'),
      events: events.map(toEventDto),
      deletedEventIds: deletedOf('event'),
    };
  }
}
