import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Patch,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { User } from '@prisma/client';
import { CurrentUser, Roles } from '../auth/decorators';
import { UserDto } from '../common/user.dto';
import { UpdateRoleDto, UpdateStatusDto } from './users.dto';
import { UsersService } from './users.service';

const uuid = new ParseUUIDPipe({ errorHttpStatusCode: HttpStatus.NOT_FOUND });

@ApiTags('Usuarios (admin)')
@ApiBearerAuth()
@Roles('admin')
@Controller('users')
export class UsersController {
  constructor(private readonly users: UsersService) {}

  @Get()
  @ApiOkResponse({ type: [UserDto] })
  list(): Promise<UserDto[]> {
    return this.users.list();
  }

  @Patch(':id/status')
  @ApiOkResponse({ type: UserDto })
  setStatus(
    @CurrentUser() actor: User,
    @Param('id', uuid) id: string,
    @Body() dto: UpdateStatusDto,
  ): Promise<UserDto> {
    return this.users.setStatus(actor, id, dto.status);
  }

  @Patch(':id/role')
  @ApiOkResponse({ type: UserDto })
  setRole(
    @CurrentUser() actor: User,
    @Param('id', uuid) id: string,
    @Body() _dto: UpdateRoleDto,
  ): Promise<UserDto> {
    return this.users.removeAdmin(actor, id);
  }

  @Delete(':id')
  @HttpCode(HttpStatus.NO_CONTENT)
  remove(@CurrentUser() actor: User, @Param('id', uuid) id: string): Promise<void> {
    return this.users.remove(actor, id);
  }
}
