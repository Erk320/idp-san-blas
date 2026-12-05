import { Controller, Get } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { Public } from '../auth/decorators';
import { PrismaService } from '../prisma/prisma.service';

export interface HealthResponse {
  status: 'ok';
  db: 'ok' | 'error';
  uptime: number;
  version: string;
}

@ApiTags('Sistema')
@Public()
@Controller('health')
export class HealthController {
  constructor(private readonly prisma: PrismaService) {}

  /** Siempre responde 200 para que Render no reinicie la API si la base tarda en despertar. */
  @Get()
  async check(): Promise<HealthResponse> {
    let db: HealthResponse['db'] = 'ok';
    try {
      await this.prisma.$queryRaw`SELECT 1`;
    } catch {
      db = 'error';
    }
    return {
      status: 'ok',
      db,
      uptime: Math.round(process.uptime()),
      version: process.env.npm_package_version ?? '0.1.0',
    };
  }
}
