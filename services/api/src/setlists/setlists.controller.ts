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
  Put,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { User } from '@prisma/client';
import { CurrentUser, Roles } from '../auth/decorators';
import {
  CreateSetlistDto,
  DuplicateSetlistDto,
  ReplaceItemsDto,
  SetlistDto,
  SetlistSummaryDto,
  UpdateSetlistDto,
} from './setlists.dto';
import { SetlistsService } from './setlists.service';

const uuid = new ParseUUIDPipe({ errorHttpStatusCode: HttpStatus.NOT_FOUND });

@ApiTags('Setlists')
@ApiBearerAuth()
@Controller('setlists')
export class SetlistsController {
  constructor(private readonly setlists: SetlistsService) {}

  @Get()
  @ApiOkResponse({ type: [SetlistSummaryDto] })
  list(): Promise<SetlistSummaryDto[]> {
    return this.setlists.list();
  }

  @Get(':id')
  @ApiOkResponse({ type: SetlistDto })
  get(@Param('id', uuid) id: string): Promise<SetlistDto> {
    return this.setlists.get(id);
  }

  @Post()
  @Roles('admin')
  @ApiOperation({ summary: 'Crear setlist (con `event`, desde un día del calendario)' })
  @ApiOkResponse({ type: SetlistDto })
  create(@CurrentUser() actor: User, @Body() dto: CreateSetlistDto): Promise<SetlistDto> {
    return this.setlists.create(actor, dto);
  }

  @Patch(':id')
  @Roles('admin')
  @ApiOkResponse({ type: SetlistDto })
  rename(
    @CurrentUser() actor: User,
    @Param('id', uuid) id: string,
    @Body() dto: UpdateSetlistDto,
  ): Promise<SetlistDto> {
    return this.setlists.rename(actor, id, dto);
  }

  @Put(':id/items')
  @Roles('admin')
  @ApiOperation({ summary: 'Reemplazar alabanzas, orden y tonos asignados' })
  @ApiOkResponse({ type: SetlistDto })
  replaceItems(
    @CurrentUser() actor: User,
    @Param('id', uuid) id: string,
    @Body() dto: ReplaceItemsDto,
  ): Promise<SetlistDto> {
    return this.setlists.replaceItems(actor, id, dto.items);
  }

  @Post(':id/duplicate')
  @Roles('admin')
  @ApiOperation({ summary: 'Duplicar el setlist a otra fecha' })
  @ApiOkResponse({ type: SetlistDto })
  duplicate(
    @CurrentUser() actor: User,
    @Param('id', uuid) id: string,
    @Body() dto: DuplicateSetlistDto,
  ): Promise<SetlistDto> {
    return this.setlists.duplicate(actor, id, dto);
  }

  @Delete(':id')
  @Roles('admin')
  @HttpCode(HttpStatus.NO_CONTENT)
  remove(@CurrentUser() actor: User, @Param('id', uuid) id: string): Promise<void> {
    return this.setlists.remove(actor, id);
  }
}
