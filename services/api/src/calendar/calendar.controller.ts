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
  Query,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { User } from '@prisma/client';
import { CurrentUser, Roles } from '../auth/decorators';
import { CalendarEventDto, CalendarQueryDto, CreateEventDto, UpdateEventDto } from './calendar.dto';
import { CalendarService } from './calendar.service';

const uuid = new ParseUUIDPipe({ errorHttpStatusCode: HttpStatus.NOT_FOUND });

@ApiTags('Calendario')
@ApiBearerAuth()
@Controller('calendar')
export class CalendarController {
  constructor(private readonly calendar: CalendarService) {}

  @Get()
  @ApiOkResponse({ type: [CalendarEventDto] })
  list(@Query() query: CalendarQueryDto): Promise<CalendarEventDto[]> {
    return this.calendar.list(query);
  }

  @Post('events')
  @Roles('admin')
  @ApiOkResponse({ type: CalendarEventDto })
  create(@CurrentUser() actor: User, @Body() dto: CreateEventDto): Promise<CalendarEventDto> {
    return this.calendar.create(actor, dto);
  }

  @Patch('events/:id')
  @Roles('admin')
  @ApiOkResponse({ type: CalendarEventDto })
  update(
    @CurrentUser() actor: User,
    @Param('id', uuid) id: string,
    @Body() dto: UpdateEventDto,
  ): Promise<CalendarEventDto> {
    return this.calendar.update(actor, id, dto);
  }

  @Delete('events/:id')
  @Roles('admin')
  @HttpCode(HttpStatus.NO_CONTENT)
  remove(@CurrentUser() actor: User, @Param('id', uuid) id: string): Promise<void> {
    return this.calendar.remove(actor, id);
  }
}
