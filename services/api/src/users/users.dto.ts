import { ApiProperty } from '@nestjs/swagger';
import { User, UserStatus } from '@prisma/client';
import { UserDto } from '../common/user.dto';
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

export class AdminUserDto extends UserDto {
  @ApiProperty({ description: 'Pidió restablecer su contraseña ("¿Olvidaste tu contraseña?")' })
  resetRequested: boolean;

  @ApiProperty({ nullable: true, description: 'Vence el código de restablecimiento vigente' })
  resetCodeExpiresAt: Date | null;

  static fromUser(user: User): AdminUserDto {
    const codeActive =
      !!user.resetCodeHash && !!user.resetCodeExpires && user.resetCodeExpires > new Date();
    return {
      ...UserDto.from(user),
      resetRequested: user.resetRequestedAt !== null,
      resetCodeExpiresAt: codeActive ? user.resetCodeExpires : null,
    };
  }
}

export class ResetCodeDto {
  @ApiProperty({ example: 'K7P-4QX' }) code: string;
  @ApiProperty() expiresAt: Date;
}
