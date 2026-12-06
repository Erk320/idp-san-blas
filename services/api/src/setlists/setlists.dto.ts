import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { SetlistSource } from '@prisma/client';
import { Transform, Type } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsOptional,
  IsString,
  IsUUID,
  Length,
  Matches,
  MaxLength,
  ValidateNested,
} from 'class-validator';
import { IsDay } from '../common/dates';
import { KEY_MSG, KEY_REGEX } from '../songs/songs.dto';

const trim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value);
/** Texto vacío → null (quita el valor). */
const emptyToNull = ({ value }: { value: unknown }) =>
  typeof value === 'string' ? value.trim() || null : value;

export const MAX_SETLIST_ITEMS = 50;

export class SetlistItemInputDto {
  @ApiProperty()
  @IsUUID('4', { message: 'Alabanza no válida.' })
  songId: string;

  @ApiPropertyOptional({ description: 'Tonalidad asignada; null = la original', example: 'A' })
  @IsOptional()
  @Transform(emptyToNull)
  @Matches(KEY_REGEX, { message: KEY_MSG })
  keyOverride?: string | null;

  @ApiPropertyOptional({ example: 'Solo piano en la primera estrofa' })
  @IsOptional()
  @Transform(emptyToNull)
  @IsString({ message: 'Nota no válida.' })
  @MaxLength(200, { message: 'La nota puede tener hasta 200 caracteres.' })
  note?: string | null;
}

export class EventInputDto {
  @ApiProperty({ example: '2026-12-14' })
  @IsDay()
  date: string;

  @ApiProperty({ example: 'Culto dominical' })
  @Transform(trim)
  @IsString({ message: 'El título del evento es obligatorio.' })
  @Length(1, 100, { message: 'El título del evento debe tener entre 1 y 100 caracteres.' })
  title: string;
}

class ItemsField {
  @ApiProperty({ type: [SetlistItemInputDto] })
  @IsArray({ message: 'Las alabanzas deben ser una lista.' })
  @ArrayMaxSize(MAX_SETLIST_ITEMS, {
    message: `Un setlist puede tener hasta ${MAX_SETLIST_ITEMS} alabanzas.`,
  })
  @ValidateNested({ each: true })
  @Type(() => SetlistItemInputDto)
  items: SetlistItemInputDto[];
}

export class CreateSetlistDto {
  @ApiProperty({ example: 'Culto dom 14 dic' })
  @Transform(trim)
  @IsString({ message: 'El nombre es obligatorio.' })
  @Length(1, 100, { message: 'El nombre debe tener entre 1 y 100 caracteres.' })
  name: string;

  @ApiPropertyOptional({ type: [SetlistItemInputDto] })
  @IsOptional()
  @IsArray({ message: 'Las alabanzas deben ser una lista.' })
  @ArrayMaxSize(MAX_SETLIST_ITEMS, {
    message: `Un setlist puede tener hasta ${MAX_SETLIST_ITEMS} alabanzas.`,
  })
  @ValidateNested({ each: true })
  @Type(() => SetlistItemInputDto)
  items?: SetlistItemInputDto[];

  @ApiPropertyOptional({
    type: EventInputDto,
    description: 'Si viene, se crea desde el calendario: evento en ese día y source = calendar',
  })
  @IsOptional()
  @ValidateNested()
  @Type(() => EventInputDto)
  event?: EventInputDto;

  @ApiPropertyOptional({
    description:
      'Asignar el nuevo setlist a un evento existente del calendario (source = calendar)',
  })
  @IsOptional()
  @IsUUID('4', { message: 'Evento no válido.' })
  eventId?: string;
}

export class UpdateSetlistDto {
  @ApiProperty()
  @Transform(trim)
  @IsString({ message: 'El nombre es obligatorio.' })
  @Length(1, 100, { message: 'El nombre debe tener entre 1 y 100 caracteres.' })
  name: string;
}

export class ReplaceItemsDto extends ItemsField {}

export class DuplicateSetlistDto {
  @ApiPropertyOptional({ description: 'Nombre de la copia; por defecto el mismo' })
  @IsOptional()
  @Transform(trim)
  @IsString()
  @Length(1, 100, { message: 'El nombre debe tener entre 1 y 100 caracteres.' })
  name?: string;

  @ApiProperty({ type: EventInputDto })
  @ValidateNested()
  @Type(() => EventInputDto)
  event: EventInputDto;
}

// ---- Respuestas ----

export class SetlistEventRefDto {
  @ApiProperty() id: string;
  @ApiProperty({ example: '2026-12-14' }) date: string;
  @ApiProperty() title: string;
}

export class SetlistSongRefDto {
  @ApiProperty() id: string;
  @ApiProperty() title: string;
  @ApiPropertyOptional() author: string | null;
  @ApiProperty() originalKey: string;
  @ApiProperty({ description: 'true si la alabanza está en la papelera' }) deleted: boolean;
}

export class SetlistItemDto {
  @ApiProperty() id: string;
  @ApiProperty() position: number;
  @ApiPropertyOptional() keyOverride: string | null;
  @ApiPropertyOptional() note: string | null;
  @ApiProperty({ type: SetlistSongRefDto }) song: SetlistSongRefDto;
}

export class SetlistSummaryDto {
  @ApiProperty() id: string;
  @ApiProperty() name: string;
  @ApiProperty({ enum: SetlistSource }) source: SetlistSource;
  @ApiProperty() itemCount: number;
  @ApiProperty({ type: [SetlistEventRefDto], description: 'Días del calendario, en orden' })
  events: SetlistEventRefDto[];
  @ApiProperty() createdAt: Date;
  @ApiProperty() updatedAt: Date;
}

export class SetlistDto extends SetlistSummaryDto {
  @ApiProperty({ type: [SetlistItemDto] }) items: SetlistItemDto[];
}
