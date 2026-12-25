import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { CommentTarget } from '@prisma/client';
import { Transform, Type } from 'class-transformer';
import { IsEnum, IsInt, IsOptional, IsString, IsUUID, Length, Max, Min } from 'class-validator';

const trim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value);

export const MAX_COMMENT_LENGTH = 2000;
export const DEFAULT_PAGE = 30;
export const MAX_PAGE = 50;

const TARGET_MSG = 'Tipo de conversación no válido (song, setlist, day o team).';

/** Único chat general del equipo. */
export const TEAM_CHAT_ID = 'general';
const BODY_MSG = `El comentario debe tener entre 1 y ${MAX_COMMENT_LENGTH} caracteres.`;

export class CommentTargetDto {
  @ApiProperty({ enum: CommentTarget })
  @IsEnum(CommentTarget, { message: TARGET_MSG })
  targetType: CommentTarget;

  @ApiProperty({
    description:
      "uuid de la alabanza o del setlist; fecha AAAA-MM-DD para un día; 'general' para el equipo",
  })
  @IsString({ message: 'Conversación no válida.' })
  @Length(1, 64, { message: 'Conversación no válida.' })
  targetId: string;
}

export class CommentsQueryDto extends CommentTargetDto {
  @ApiPropertyOptional({ description: 'id del comentario más antiguo recibido (página siguiente)' })
  @IsOptional()
  @IsUUID('4', { message: 'Cursor no válido.' })
  cursor?: string;

  @ApiPropertyOptional({ default: DEFAULT_PAGE, maximum: MAX_PAGE })
  @IsOptional()
  @Type(() => Number)
  @IsInt({ message: 'Límite no válido.' })
  @Min(1, { message: 'Límite no válido.' })
  @Max(MAX_PAGE, { message: `El límite máximo es ${MAX_PAGE}.` })
  limit?: number;
}

export class CreateCommentDto extends CommentTargetDto {
  @ApiProperty({ example: '¿La tocamos un tono más abajo?' })
  @Transform(trim)
  @IsString({ message: BODY_MSG })
  @Length(1, MAX_COMMENT_LENGTH, { message: BODY_MSG })
  body: string;

  @ApiPropertyOptional({
    description: 'Id generado en el teléfono; reenviar con el mismo id no duplica el comentario',
  })
  @IsOptional()
  @IsUUID('4', { message: 'Id de cliente no válido.' })
  clientId?: string;
}

export class UpdateCommentDto {
  @ApiProperty()
  @Transform(trim)
  @IsString({ message: BODY_MSG })
  @Length(1, MAX_COMMENT_LENGTH, { message: BODY_MSG })
  body: string;
}

// ---- Respuestas ----

export class CommentAuthorDto {
  @ApiProperty() id: string;
  @ApiPropertyOptional({ description: 'null si el usuario fue eliminado' }) username: string | null;
  @ApiProperty({ example: 'Ana' }) displayName: string;
  @ApiProperty({ example: 'guitar_blue' }) avatarKey: string;
  @ApiProperty() deleted: boolean;
}

export class CommentDto {
  @ApiProperty() id: string;
  @ApiProperty({ enum: CommentTarget }) targetType: CommentTarget;
  @ApiProperty() targetId: string;
  @ApiProperty() body: string;
  @ApiPropertyOptional() clientId: string | null;
  @ApiProperty() createdAt: Date;
  @ApiPropertyOptional() editedAt: Date | null;
  @ApiProperty({ type: CommentAuthorDto }) author: CommentAuthorDto;
}

export class CommentPageDto {
  @ApiProperty({ type: [CommentDto], description: 'Del más nuevo al más antiguo' })
  items: CommentDto[];
  @ApiPropertyOptional({ description: 'Pasar como `cursor` para la página siguiente' })
  nextCursor: string | null;
}

/** Evento SSE `comment`. */
export class CommentEventDto {
  @ApiProperty({ enum: ['created', 'updated', 'deleted'] }) action:
    'created' | 'updated' | 'deleted';
  @ApiProperty({ type: CommentDto }) comment: CommentDto;
}

export class UnreadQueryDto {
  @ApiProperty({ enum: CommentTarget })
  @IsEnum(CommentTarget, { message: TARGET_MSG })
  targetType: CommentTarget;
}

export class CommentUnreadDto {
  @ApiProperty()
  targetId: string;

  @ApiProperty({ description: 'Comentarios de otros desde la última vez que se abrió el chat' })
  count: number;
}
