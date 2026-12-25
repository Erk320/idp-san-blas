import { HealthController } from './health.controller';
import { PrismaService } from '../prisma/prisma.service';

describe('HealthController', () => {
  it('reporta db "ok" cuando la base responde', async () => {
    const prisma = { $queryRaw: jest.fn().mockResolvedValue([{ '?column?': 1 }]) };
    const controller = new HealthController(prisma as unknown as PrismaService);
    const res = await controller.check();
    expect(res.status).toBe('ok');
    expect(res.db).toBe('ok');
  });

  it('reporta db "error" sin fallar cuando la base no responde', async () => {
    const prisma = { $queryRaw: jest.fn().mockRejectedValue(new Error('sin conexión')) };
    const controller = new HealthController(prisma as unknown as PrismaService);
    const res = await controller.check();
    expect(res.status).toBe('ok');
    expect(res.db).toBe('error');
  });

  it('el chequeo de Render no consulta la base', () => {
    const prisma = { $queryRaw: jest.fn() };
    const controller = new HealthController(prisma as unknown as PrismaService);
    expect(controller.live().status).toBe('ok');
    expect(prisma.$queryRaw).not.toHaveBeenCalled();
  });
});
