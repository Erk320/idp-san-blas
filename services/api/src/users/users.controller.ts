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
  Post,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { User } from '@prisma/client';
import { CurrentUser, Roles } from '../auth/decorators';
import { AdminUserDto, ResetCodeDto, UpdateRoleDto, UpdateStatusDto } from './users.dto';
import { UsersService } from './users.service';

const uuid = new ParseUUIDPipe({ errorHttpStatusCode: HttpStatus.NOT_FOUND });

@ApiTags('Usuarios (admin)')
@ApiBearerAuth()
@Roles('admin')
@Controller('users')
export class UsersController {
  constructor(private readonly users: UsersService) {}

  @Get()
  @ApiOkResponse({ type: [AdminUserDto] })
  list(): Promise<AdminUserDto[]> {
    return this.users.list();
  }

  @Patch(':id/status')
  @ApiOkResponse({ type: AdminUserDto })
  setStatus(
    @CurrentUser() actor: User,
    @Param('id', uuid) id: string,
    @Body() dto: UpdateStatusDto,
  ): Promise<AdminUserDto> {
    return this.users.setStatus(actor, id, dto.status);
  }

  @Patch(':id/role')
  @ApiOkResponse({ type: AdminUserDto })
  setRole(
    @CurrentUser() actor: User,
    @Param('id', uuid) id: string,
    @Body() _dto: UpdateRoleDto,
  ): Promise<AdminUserDto> {
    return this.users.removeAdmin(actor, id);
  }

  @Post(':id/password-reset')
  @HttpCode(HttpStatus.OK)
  @ApiOkResponse({ type: ResetCodeDto })
  createResetCode(
    @CurrentUser() actor: User,
    @Param('id', uuid) id: string,
  ): Promise<ResetCodeDto> {
    return this.users.createResetCode(actor, id);
  }

  @Delete(':id/password-reset-request')
  @HttpCode(HttpStatus.NO_CONTENT)
  dismissResetRequest(@Param('id', uuid) id: string): Promise<void> {
    return this.users.dismissResetRequest(id);
  }

  @Delete(':id')
  @HttpCode(HttpStatus.NO_CONTENT)
  remove(@CurrentUser() actor: User, @Param('id', uuid) id: string): Promise<void> {
    return this.users.remove(actor, id);
  }
}
