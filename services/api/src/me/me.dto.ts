import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsIn, IsOptional, IsString, Length, Matches, MaxLength } from 'class-validator';
import {
  AVATAR_MSG,
  DISPLAY_NAME_MSG,
  PASSWORD_MSG,
  USERNAME_MSG,
  USERNAME_REGEX,
} from '../auth/auth.dto';
import { AVATAR_KEYS } from '../common/avatars';
import { UserDto } from '../common/user.dto';

export class UpdateMeDto {
  @ApiPropertyOptional()
  @IsOptional()
  @Transform(({ value }) => (typeof value === 'string' ? value.trim().toLowerCase() : value))
  @IsString({ message: USERNAME_MSG })
  @Matches(USERNAME_REGEX, { message: USERNAME_MSG })
  username?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value))
  @IsString({ message: DISPLAY_NAME_MSG })
  @Length(1, 60, { message: DISPLAY_NAME_MSG })
  displayName?: string;

  @ApiPropertyOptional({ enum: AVATAR_KEYS })
  @IsOptional()
  @IsIn(AVATAR_KEYS, { message: AVATAR_MSG })
  avatarKey?: string;
}

export class ChangePasswordDto {
  @ApiProperty()
  @IsString({ message: 'Escribe tu contraseña actual.' })
  @MaxLength(128, { message: PASSWORD_MSG })
  currentPassword: string;

  @ApiProperty({ minLength: 8 })
  @IsString({ message: PASSWORD_MSG })
  @Length(8, 128, { message: PASSWORD_MSG })
  newPassword: string;
}

export class ElevateDto {
  @ApiProperty()
  @IsString({ message: 'Escribe la Master Password.' })
  @MaxLength(128, { message: 'La Master Password es demasiado larga.' })
  masterPassword: string;
}

export class ElevateResponseDto {
  @ApiProperty({ type: UserDto }) user: UserDto;
  @ApiProperty({
    description: 'Si es true, la app debe pedir de inmediato una nueva Master Password',
  })
  mustChangeMasterPassword: boolean;
}

export class MeResponseDto extends UserDto {
  @ApiPropertyOptional({
    description: 'Solo para admins: la Master Password inicial aún no se ha cambiado',
  })
  mustChangeMasterPassword?: boolean;
}
