import { Controller, Get, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { SyncQueryDto, SyncResponseDto } from './sync.dto';
import { SyncService } from './sync.service';

@ApiTags('Sincronización')
@ApiBearerAuth()
@Controller('sync')
export class SyncController {
  constructor(private readonly sync: SyncService) {}

  @Get()
  @ApiOkResponse({ type: SyncResponseDto })
  get(@Query() query: SyncQueryDto): Promise<SyncResponseDto> {
    return this.sync.sync(query.since ? new Date(query.since) : undefined);
  }
}
