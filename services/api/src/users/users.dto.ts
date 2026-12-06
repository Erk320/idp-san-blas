import { ApiProperty } from '@nestjs/swagger';
import { UserStatus } from '@prisma/client';
import { IsIn } from 'class-validator';

/** `active` aprueba una cuenta pendiente o rehabilita una deshabilitada. */
export class UpdateStatusDto {
  @ApiProperty({ enum: ['active', 'disabled'] })
  @IsIn(['active', 'disabled'], { message: 'Estado no válido (active o disabled).' })
  status: Exclude<UserStatus, 'pending'>;
}

/** Los admins solo pueden quitar el rol; ascender se hace con la Master Password. */
export class UpdateRoleDto {
  @ApiProperty({ enum: ['user'] })
  @IsIn(['user'], {
    message: 'Solo se puede quitar el rol de admin. Para ser admin se usa la Master Password.',
  })
  role: 'user';
}
