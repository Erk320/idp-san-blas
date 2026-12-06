import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsOptional, IsString, IsUUID, Length, ValidateIf } from 'class-validator';
import { IsDay } from '../common/dates';

const trim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value);

export class CalendarQueryDto {
  @ApiProperty({ example: '2026-12-01' })
  @IsDay()
  from: string;

  @ApiProperty({ example: '2026-12-31' })
  @IsDay()
  to: string;
}

export class CreateEventDto {
  @ApiProperty({ example: '2026-12-14' })
  @IsDay()
  date: string;

  @ApiProperty({ example: 'Culto dominical' })
  @Transform(trim)
  @IsString({ message: 'El título del evento es obligatorio.' })
  @Length(1, 100, { message: 'El título del evento debe tener entre 1 y 100 caracteres.' })
  title: string;

  @ApiPropertyOptional({ description: 'Setlist existente para este día' })
  @IsOptional()
  @IsUUID('4', { message: 'Setlist no válido.' })
  setlistId?: string | null;
}

export class UpdateEventDto {
  @ApiPropertyOptional({ example: '2026-12-14' })
  @IsOptional()
  @IsDay()
  date?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @Transform(trim)
  @IsString({ message: 'El título del evento es obligatorio.' })
  @Length(1, 100, { message: 'El título del evento debe tener entre 1 y 100 caracteres.' })
  title?: string;

  @ApiPropertyOptional({ description: 'null quita el setlist del día', nullable: true })
  @ValidateIf((_, value) => value !== null && value !== undefined)
  @IsUUID('4', { message: 'Setlist no válido.' })
  setlistId?: string | null;
}

export class EventSetlistRefDto {
  @ApiProperty() id: string;
  @ApiProperty() name: string;
  @ApiProperty() itemCount: number;
}

export class CalendarEventDto {
  @ApiProperty() id: string;
  @ApiProperty({ example: '2026-12-14' }) date: string;
  @ApiProperty() title: string;
  @ApiPropertyOptional({ type: EventSetlistRefDto, nullable: true })
  setlist: EventSetlistRefDto | null;
}
