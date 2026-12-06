import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsInt, IsOptional, IsString, IsUUID, Length, Max, Min } from 'class-validator';

export const MASTER_MSG = 'La Master Password debe tener entre 8 y 128 caracteres.';

export class ChangeMasterPasswordDto {
  @ApiProperty({ minLength: 8 })
  @IsString({ message: MASTER_MSG })
  @Length(8, 128, { message: MASTER_MSG })
  newMasterPassword: string;
}

export class AuditQueryDto {
  @ApiPropertyOptional({ description: 'id del último registro recibido (paginación)' })
  @IsOptional()
  @IsUUID('4', { message: 'Cursor no válido.' })
  cursor?: string;

  @ApiPropertyOptional({ default: 50, maximum: 100 })
  @IsOptional()
  @Type(() => Number)
  @IsInt({ message: 'El límite debe ser un número entero.' })
  @Min(1, { message: 'El límite mínimo es 1.' })
  @Max(100, { message: 'El límite máximo es 100.' })
  limit?: number;
}

export class AuditEntryDto {
  @ApiProperty() id: string;
  @ApiProperty() action: string;
  @ApiPropertyOptional({ example: 'song:5f…' }) target: string | null;
  @ApiPropertyOptional({ description: 'Nombre legible del objeto, si todavía existe' })
  targetLabel: string | null;
  @ApiProperty() createdAt: Date;
  @ApiPropertyOptional({ description: 'null si el usuario fue eliminado' })
  actor: { id: string; username: string; displayName: string } | null;
}

export class AuditPageDto {
  @ApiProperty({ type: [AuditEntryDto] }) items: AuditEntryDto[];
  @ApiPropertyOptional() nextCursor: string | null;
}
