import { Body, Controller, Get, HttpCode, HttpStatus, Patch, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { User } from '@prisma/client';
import { CurrentUser, Roles } from '../auth/decorators';
import { AuditService } from '../common/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import { AuditPageDto, AuditQueryDto, ChangeMasterPasswordDto } from './admin.dto';
import { auditTargetLabels, labelFor } from './audit-labels';
import { MasterPasswordService } from './master-password.service';

@ApiTags('Admin')
@ApiBearerAuth()
@Roles('admin')
@Controller('admin')
export class AdminController {
  constructor(
    private readonly prisma: PrismaService,
    private readonly master: MasterPasswordService,
    private readonly audit: AuditService,
  ) {}

  @Patch('master-password')
  @HttpCode(HttpStatus.NO_CONTENT)
  async changeMasterPassword(
    @CurrentUser() actor: User,
    @Body() dto: ChangeMasterPasswordDto,
  ): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      await this.master.change(dto.newMasterPassword, tx);
      await this.audit.log(actor.id, 'master_password.change', undefined, tx);
    });
  }

  @Get('audit')
  @ApiOkResponse({ type: AuditPageDto })
  async auditLog(@Query() query: AuditQueryDto): Promise<AuditPageDto> {
    const limit = query.limit ?? 50;
    const rows = await this.prisma.auditLog.findMany({
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      include: { actor: { select: { id: true, username: true, displayName: true } } },
    });
    const page = rows.slice(0, limit);
    const labels = await auditTargetLabels(
      this.prisma,
      page.map((r) => r.target),
    );
    const items = page.map((r) => ({
      id: r.id,
      action: r.action,
      target: r.target,
      targetLabel: labelFor(labels, r.target),
      createdAt: r.createdAt,
      actor: r.actor,
    }));
    return { items, nextCursor: rows.length > limit ? items[items.length - 1].id : null };
  }
}
