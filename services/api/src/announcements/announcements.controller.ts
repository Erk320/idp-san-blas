import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Post,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { User } from '@prisma/client';
import { CurrentUser, Roles } from '../auth/decorators';
import { AnnouncementDto, CreateAnnouncementDto, UnreadCountDto } from './announcements.dto';
import { AnnouncementsService } from './announcements.service';

const uuid = new ParseUUIDPipe({ errorHttpStatusCode: HttpStatus.NOT_FOUND });

@ApiTags('Comunicados')
@ApiBearerAuth()
@Controller('announcements')
export class AnnouncementsController {
  constructor(private readonly announcements: AnnouncementsService) {}

  @Get()
  @ApiOkResponse({ type: [AnnouncementDto] })
  list(@CurrentUser() user: User): Promise<AnnouncementDto[]> {
    return this.announcements.list(user);
  }

  @Get('unread-count')
  @ApiOkResponse({ type: UnreadCountDto })
  unreadCount(@CurrentUser() user: User): Promise<UnreadCountDto> {
    return this.announcements.unreadCount(user);
  }

  @Post()
  @Roles('admin')
  @ApiOkResponse({ type: AnnouncementDto })
  create(@CurrentUser() actor: User, @Body() dto: CreateAnnouncementDto): Promise<AnnouncementDto> {
    return this.announcements.create(actor, dto);
  }

  @Post(':id/read')
  @HttpCode(HttpStatus.NO_CONTENT)
  markRead(@CurrentUser() user: User, @Param('id', uuid) id: string): Promise<void> {
    return this.announcements.markRead(user, id);
  }
}
