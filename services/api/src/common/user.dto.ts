import { ApiProperty } from '@nestjs/swagger';
import { Role, User, UserStatus } from '@prisma/client';

/** Representación pública de un usuario: nunca incluye el hash de la contraseña. */
export class UserDto {
  @ApiProperty() id: string;
  @ApiProperty({ description: 'El "ID" con el que inicia sesión' }) username: string;
  @ApiProperty() displayName: string;
  @ApiProperty({ example: 'guitar_blue' }) avatarKey: string;
  @ApiProperty({ enum: Role }) role: Role;
  @ApiProperty({ enum: UserStatus }) status: UserStatus;
  @ApiProperty() createdAt: Date;

  static from(user: User): UserDto {
    return {
      id: user.id,
      username: user.username,
      displayName: user.displayName,
      avatarKey: user.avatarKey,
      role: user.role,
      status: user.status,
      createdAt: user.createdAt,
    };
  }
}
