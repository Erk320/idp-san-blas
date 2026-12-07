import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsIn, IsOptional, IsString, Length, Matches, MaxLength } from 'class-validator';
import { AVATAR_KEYS } from '../common/avatars';
import { UserDto } from '../common/user.dto';

export const USERNAME_REGEX = /^[a-z0-9._]{3,30}$/;
const trimLower = ({ value }: { value: unknown }) =>
  typeof value === 'string' ? value.trim().toLowerCase() : value;
const trim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value);

export const USERNAME_MSG =
  'El ID debe tener de 3 a 30 caracteres: letras minúsculas, números, punto o guion bajo.';
export const PASSWORD_MSG = 'La contraseña debe tener entre 8 y 128 caracteres.';
export const DISPLAY_NAME_MSG = 'El nombre debe tener entre 1 y 60 caracteres.';
export const AVATAR_MSG = 'Avatar no válido.';

export class RegisterDto {
  @ApiProperty({ example: 'juan.perez' })
  @Transform(trimLower)
  @IsString({ message: USERNAME_MSG })
  @Matches(USERNAME_REGEX, { message: USERNAME_MSG })
  username: string;

  @ApiProperty({ example: 'Juan Pérez' })
  @Transform(trim)
  @IsString({ message: DISPLAY_NAME_MSG })
  @Length(1, 60, { message: DISPLAY_NAME_MSG })
  displayName: string;

  @ApiProperty({ minLength: 8 })
  @IsString({ message: PASSWORD_MSG })
  @Length(8, 128, { message: PASSWORD_MSG })
  password: string;

  @ApiPropertyOptional({ enum: AVATAR_KEYS })
  @IsOptional()
  @IsIn(AVATAR_KEYS, { message: AVATAR_MSG })
  avatarKey?: string;
}

export class LoginDto {
  @ApiProperty()
  @Transform(trimLower)
  @IsString({ message: 'Escribe tu ID.' })
  @MaxLength(30, { message: USERNAME_MSG })
  username: string;

  @ApiProperty()
  @IsString({ message: 'Escribe tu contraseña.' })
  @MaxLength(128, { message: PASSWORD_MSG })
  password: string;
}

export class RefreshDto {
  @ApiProperty()
  @IsString({ message: 'Falta el refresh token.' })
  refreshToken: string;
}

export class TokensDto {
  @ApiProperty() accessToken: string;
  @ApiProperty() refreshToken: string;
  @ApiProperty({ description: 'Segundos de validez del access token' }) expiresIn: number;
}

export class AuthResponseDto extends TokensDto {
  @ApiProperty({ type: UserDto }) user: UserDto;
}

export class ResetRequestDto {
  @ApiProperty()
  @Transform(trimLower)
  @IsString({ message: 'Escribe tu ID.' })
  @Length(1, 30, { message: 'Escribe tu ID.' })
  username: string;
}

export class ResetConfirmDto extends ResetRequestDto {
  @ApiProperty({ example: 'K7P-4QX', description: 'Código que entregó un administrador' })
  @IsString({ message: 'Escribe el código.' })
  @Length(1, 20, { message: 'Escribe el código.' })
  code: string;

  @ApiProperty({ minLength: 8 })
  @IsString({ message: PASSWORD_MSG })
  @Length(8, 128, { message: PASSWORD_MSG })
  newPassword: string;
}
