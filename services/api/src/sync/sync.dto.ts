import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsISO8601, IsOptional } from 'class-validator';
import { CalendarEventDto } from '../calendar/calendar.dto';
import { SetlistDto } from '../setlists/setlists.dto';
import { SongDto } from '../songs/songs.dto';

export class SyncQueryDto {
  @ApiPropertyOptional({
    description: '`serverTime` de la sincronización anterior; sin él se envía todo',
    example: '2026-12-10T18:00:00.000Z',
  })
  @IsOptional()
  @IsISO8601({ strict: true }, { message: 'Fecha de sincronización no válida.' })
  since?: string;
}

export class SyncResponseDto {
  @ApiProperty({ description: 'Usar como `since` en la próxima sincronización' })
  serverTime: Date;

  @ApiProperty({ description: 'true: es todo; el teléfono reemplaza su caché' })
  full: boolean;

  @ApiProperty({ type: [SongDto] }) songs: SongDto[];
  @ApiProperty({ type: [String] }) deletedSongIds: string[];
  @ApiProperty({ type: [SetlistDto] }) setlists: SetlistDto[];
  @ApiProperty({ type: [String] }) deletedSetlistIds: string[];
  @ApiProperty({ type: [CalendarEventDto] }) events: CalendarEventDto[];
  @ApiProperty({ type: [String] }) deletedEventIds: string[];
}
