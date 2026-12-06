import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsBoolean, IsOptional, IsString, Length } from 'class-validator';

const trim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value);

export const MAX_ANNOUNCEMENTS = 100;

export class CreateAnnouncementDto {
  @ApiProperty({ example: 'Ensayo el sábado a las 17:00' })
  @Transform(trim)
  @IsString({ message: 'El título es obligatorio.' })
  @Length(1, 100, { message: 'El título debe tener entre 1 y 100 caracteres.' })
  title: string;

  @ApiProperty({ example: 'Traigan sus instrumentos afinados.' })
  @Transform(trim)
  @IsString({ message: 'El texto es obligatorio.' })
  @Length(1, 4000, { message: 'El texto debe tener entre 1 y 4000 caracteres.' })
  body: string;

  @ApiPropertyOptional({ default: false, description: 'Fijado arriba de la lista' })
  @IsOptional()
  @IsBoolean({ message: 'Valor de "fijado" no válido.' })
  pinned?: boolean;
}

export class AnnouncementAuthorDto {
  @ApiProperty() id: string;
  @ApiProperty() displayName: string;
  @ApiProperty() avatarKey: string;
}

export class AnnouncementDto {
  @ApiProperty() id: string;
  @ApiProperty() title: string;
  @ApiProperty() body: string;
  @ApiProperty() pinned: boolean;
  @ApiProperty() createdAt: Date;
  @ApiPropertyOptional({
    type: AnnouncementAuthorDto,
    description: 'null si el autor ya no existe',
  })
  author: AnnouncementAuthorDto | null;
  @ApiProperty({ description: 'Si el usuario actual ya lo leyó' }) read: boolean;
}

export class UnreadCountDto {
  @ApiProperty() count: number;
}
