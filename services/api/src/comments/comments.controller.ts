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
import { CurrentUser } from '../auth/decorators';
import {
  CommentDto,
  CommentPageDto,
  CommentsQueryDto,
  CommentTargetDto,
  CommentUnreadDto,
  CreateCommentDto,
  UnreadQueryDto,
  UpdateCommentDto,
} from './comments.dto';
import { CommentsService } from './comments.service';

const uuid = new ParseUUIDPipe({ errorHttpStatusCode: HttpStatus.NOT_FOUND });

@ApiTags('Comentarios')
@ApiBearerAuth()
@Controller('comments')
export class CommentsController {
  constructor(private readonly comments: CommentsService) {}

  @Get()
  @ApiOkResponse({ type: CommentPageDto })
  list(@Query() query: CommentsQueryDto): Promise<CommentPageDto> {
    return this.comments.list(query);
  }

  @Get('unread')
  @ApiOkResponse({ type: [CommentUnreadDto] })
  unread(@CurrentUser() user: User, @Query() query: UnreadQueryDto): Promise<CommentUnreadDto[]> {
    return this.comments.unread(user, query.targetType);
  }

  @Post('read')
  @HttpCode(HttpStatus.NO_CONTENT)
  markRead(@CurrentUser() user: User, @Body() dto: CommentTargetDto): Promise<void> {
    return this.comments.markRead(user, dto);
  }

  @Post()
  @ApiOkResponse({ type: CommentDto })
  create(@CurrentUser() actor: User, @Body() dto: CreateCommentDto): Promise<CommentDto> {
    return this.comments.create(actor, dto);
  }

  @Patch(':id')
  @ApiOkResponse({ type: CommentDto })
  update(
    @CurrentUser() actor: User,
    @Param('id', uuid) id: string,
    @Body() dto: UpdateCommentDto,
  ): Promise<CommentDto> {
    return this.comments.update(actor, id, dto);
  }

  @Delete(':id')
  @HttpCode(HttpStatus.NO_CONTENT)
  remove(@CurrentUser() actor: User, @Param('id', uuid) id: string): Promise<void> {
    return this.comments.remove(actor, id);
  }
}
