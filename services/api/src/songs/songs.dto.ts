import { ApiProperty, ApiPropertyOptional, PartialType } from '@nestjs/swagger';
import { Song } from '@prisma/client';
import { Transform } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsInt,
  IsOptional,
  IsString,
  IsUrl,
  Length,
  Matches,
  Max,
  MaxLength,
  Min,
} from 'class-validator';

/** Tonalidad: C, C#, Db, … con "m" opcional para menor (Am, F#m, Bbm). */
export const KEY_REGEX = /^[A-G](#|b)?m?$/;
export const KEY_MSG = 'Tonalidad no válida. Ejemplos: G, Bb, F#m.';

const trim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value);
const normalizeTags = ({ value }: { value: unknown }) =>
  Array.isArray(value)
    ? [
        ...new Set(
          value
            .filter((t): t is string => typeof t === 'string')
            .map((t) => t.trim().toLowerCase())
            .filter(Boolean),
        ),
      ]
    : value;

export class CreateSongDto {
  @ApiProperty({ example: 'Cuán grande es Él' })
  @Transform(trim)
  @IsString({ message: 'El título es obligatorio.' })
  @Length(1, 200, { message: 'El título debe tener entre 1 y 200 caracteres.' })
  title: string;

  @ApiPropertyOptional()
  @IsOptional()
  @Transform(trim)
  @IsString({ message: 'Autor no válido.' })
  @MaxLength(200, { message: 'El autor no puede superar 200 caracteres.' })
  author?: string;

  @ApiProperty({ example: 'G' })
  @IsString({ message: KEY_MSG })
  @Matches(KEY_REGEX, { message: KEY_MSG })
  originalKey: string;

  @ApiPropertyOptional({ example: 72 })
  @IsOptional()
  @IsInt({ message: 'El BPM debe ser un número entero.' })
  @Min(20, { message: 'El BPM mínimo es 20.' })
  @Max(300, { message: 'El BPM máximo es 300.' })
  bpm?: number;

  @ApiPropertyOptional({ example: '4/4' })
  @IsOptional()
  @Matches(/^\d{1,2}\/\d{1,2}$/, { message: 'Compás no válido. Ejemplo: 4/4.' })
  timeSignature?: string;

  @ApiProperty({
    description: 'Letra con acordes en formato ChordPro',
    example: '[G]Cuán grande es [D]Él',
  })
  @IsString({ message: 'La letra es obligatoria.' })
  @MaxLength(50_000, { message: 'La letra es demasiado larga.' })
  content: string;

  @ApiPropertyOptional({ type: [String], example: ['adoración', 'lenta'] })
  @IsOptional()
  @Transform(normalizeTags)
  @IsArray({ message: 'Las etiquetas deben ser una lista.' })
  @ArrayMaxSize(20, { message: 'Máximo 20 etiquetas.' })
  @IsString({ each: true, message: 'Etiqueta no válida.' })
  @MaxLength(30, { each: true, message: 'Cada etiqueta puede tener hasta 30 caracteres.' })
  tags?: string[];

  @ApiPropertyOptional({ example: 'https://youtube.com/watch?v=...' })
  @IsOptional()
  @IsUrl({ require_protocol: true }, { message: 'El enlace de referencia no es una URL válida.' })
  @MaxLength(500, { message: 'El enlace es demasiado largo.' })
  referenceUrl?: string;
}

export class UpdateSongDto extends PartialType(CreateSongDto) {}

export class SongQueryDto {
  @ApiPropertyOptional({ description: 'Busca en título, autor y letra' })
  @IsOptional()
  @Transform(trim)
  @IsString()
  @MaxLength(100, { message: 'La búsqueda es demasiado larga.' })
  q?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @Transform(({ value }) => (typeof value === 'string' ? value.trim().toLowerCase() : value))
  @IsString()
  tag?: string;

  @ApiPropertyOptional({ description: 'Tonalidad original', example: 'G' })
  @IsOptional()
  @Matches(KEY_REGEX, { message: KEY_MSG })
  key?: string;
}

/** Alabanza en la papelera. */
export class TrashedSongDto {
  @ApiProperty() id: string;
  @ApiProperty() title: string;
  @ApiPropertyOptional() author: string | null;
  @ApiProperty() originalKey: string;
  @ApiProperty() deletedAt: Date;

  static from(s: Song): TrashedSongDto {
    return {
      id: s.id,
      title: s.title,
      author: s.author,
      originalKey: s.originalKey,
      deletedAt: s.deletedAt!,
    };
  }
}

export class SongSummaryDto {
  @ApiProperty() id: string;
  @ApiProperty() title: string;
  @ApiPropertyOptional() author: string | null;
  @ApiProperty() originalKey: string;
  @ApiPropertyOptional() bpm: number | null;
  @ApiPropertyOptional() timeSignature: string | null;
  @ApiProperty({ type: [String] }) tags: string[];
  @ApiProperty() updatedAt: Date;

  static from(s: Song): SongSummaryDto {
    return {
      id: s.id,
      title: s.title,
      author: s.author,
      originalKey: s.originalKey,
      bpm: s.bpm,
      timeSignature: s.timeSignature,
      tags: s.tags,
      updatedAt: s.updatedAt,
    };
  }
}

export class SongDto extends SongSummaryDto {
  @ApiProperty() content: string;
  @ApiPropertyOptional() referenceUrl: string | null;
  @ApiPropertyOptional() createdById: string | null;
  @ApiProperty() createdAt: Date;

  static fromSong(s: Song): SongDto {
    return {
      ...SongSummaryDto.from(s),
      content: s.content,
      referenceUrl: s.referenceUrl,
      createdById: s.createdById,
      createdAt: s.createdAt,
    };
  }
}
