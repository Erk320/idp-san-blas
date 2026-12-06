import { Body, Controller, Get, HttpCode, HttpStatus, Patch, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { User } from '@prisma/client';
import { AuthResponseDto } from '../auth/auth.dto';
import { AllowPending, ClientIp, CurrentUser } from '../auth/decorators';
import { UserDto } from '../common/user.dto';
import {
  ChangePasswordDto,
  ElevateDto,
  ElevateResponseDto,
  MeResponseDto,
  UpdateMeDto,
} from './me.dto';
import { MeService } from './me.service';

@ApiTags('Mi cuenta')
@ApiBearerAuth()
@AllowPending()
@Controller('me')
export class MeController {
  constructor(private readonly me: MeService) {}

  @Get()
  @ApiOkResponse({ type: MeResponseDto })
  get(@CurrentUser() user: User): Promise<MeResponseDto> {
    return this.me.get(user);
  }

  @Patch()
  @ApiOkResponse({ type: UserDto })
  update(@CurrentUser() user: User, @Body() dto: UpdateMeDto): Promise<UserDto> {
    return this.me.update(user, dto);
  }

  @Patch('password')
  @ApiOkResponse({ type: AuthResponseDto })
  changePassword(
    @CurrentUser() user: User,
    @Body() dto: ChangePasswordDto,
  ): Promise<AuthResponseDto> {
    return this.me.changePassword(user, dto);
  }

  @Post('elevate')
  @HttpCode(HttpStatus.OK)
  @ApiOkResponse({ type: ElevateResponseDto })
  elevate(
    @CurrentUser() user: User,
    @Body() dto: ElevateDto,
    @ClientIp() ip: string,
  ): Promise<ElevateResponseDto> {
    return this.me.elevate(user, dto.masterPassword, ip);
  }
}
