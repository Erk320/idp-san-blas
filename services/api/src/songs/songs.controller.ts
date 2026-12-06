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
import {
  CreateSongDto,
  SongDto,
  SongQueryDto,
  SongSummaryDto,
  TrashedSongDto,
  UpdateSongDto,
} from './songs.dto';
import { SongsService } from './songs.service';

const uuid = new ParseUUIDPipe({ errorHttpStatusCode: HttpStatus.NOT_FOUND });

@ApiTags('Alabanzas')
@ApiBearerAuth()
@Controller('songs')
export class SongsController {
  constructor(private readonly songs: SongsService) {}

  @Get()
  @ApiOkResponse({ type: [SongSummaryDto] })
  list(@Query() query: SongQueryDto): Promise<SongSummaryDto[]> {
    return this.songs.list(query);
  }

  /** Antes de `:id` para que "trash" no se tome como id. */
  @Get('trash')
  @Roles('admin')
  @ApiOkResponse({ type: [TrashedSongDto] })
  trash(): Promise<TrashedSongDto[]> {
    return this.songs.trash();
  }

  @Post(':id/restore')
  @Roles('admin')
  @HttpCode(HttpStatus.OK)
  @ApiOkResponse({ type: SongDto })
  restore(@CurrentUser() actor: User, @Param('id', uuid) id: string): Promise<SongDto> {
    return this.songs.restore(actor, id);
  }

  @Get(':id')
  @ApiOkResponse({ type: SongDto })
  get(@Param('id', uuid) id: string): Promise<SongDto> {
    return this.songs.get(id);
  }

  @Post()
  @Roles('admin')
  @ApiOkResponse({ type: SongDto })
  create(@CurrentUser() actor: User, @Body() dto: CreateSongDto): Promise<SongDto> {
    return this.songs.create(actor, dto);
  }

  @Patch(':id')
  @Roles('admin')
  @ApiOkResponse({ type: SongDto })
  update(
    @CurrentUser() actor: User,
    @Param('id', uuid) id: string,
    @Body() dto: UpdateSongDto,
  ): Promise<SongDto> {
    return this.songs.update(actor, id, dto);
  }

  @Delete(':id')
  @Roles('admin')
  @HttpCode(HttpStatus.NO_CONTENT)
  remove(@CurrentUser() actor: User, @Param('id', uuid) id: string): Promise<void> {
    return this.songs.remove(actor, id);
  }
}
