import { ApiProperty } from '@nestjs/swagger';
import { UserStatus } from '@prisma/client';
import { IsIn } from 'class-validator';

export class UpdateStatusDto {
  @ApiProperty({ enum: UserStatus })
  @IsIn(Object.values(UserStatus), { message: 'Estado no válido (active o disabled).' })
  status: UserStatus;
}

/** Los admins solo pueden quitar el rol; ascender se hace con la Master Password. */
export class UpdateRoleDto {
  @ApiProperty({ enum: ['user'] })
  @IsIn(['user'], {
    message: 'Solo se puede quitar el rol de admin. Para ser admin se usa la Master Password.',
  })
  role: 'user';
}
