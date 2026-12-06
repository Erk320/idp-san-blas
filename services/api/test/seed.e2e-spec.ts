import { INestApplication } from '@nestjs/common';
import { PrismaClient } from '@prisma/client';
import request from 'supertest';
import { seed } from '../src/seed';
import { bearer, createApp, register, resetDatabase } from './helpers';

describe('Semilla: recuperar la Master Password (e2e)', () => {
  let app: INestApplication;
  let http: ReturnType<typeof request>;
  const prisma = new PrismaClient();

  beforeAll(async () => {
    await resetDatabase();
    app = await createApp();
    http = request(app.getHttpServer());
  });

  afterAll(async () => {
    await app.close();
    await prisma.$disconnect();
  });

  it('sin RESET_MASTER_PASSWORD no toca una Master Password ya cambiada', async () => {
    const ana = await register(app, 'ana');
    await http
      .post('/api/v1/me/elevate')
      .set(bearer(ana))
      .send({ masterPassword: 'Master Password' })
      .expect(200);
    await http
      .patch('/api/v1/admin/master-password')
      .set(bearer(ana))
      .send({ newMasterPassword: 'Olvidada2026' })
      .expect(204);

    await seed(prisma, false);

    const bob = await register(app, 'bob');
    await http
      .post('/api/v1/me/elevate')
      .set(bearer(bob))
      .send({ masterPassword: 'Master Password' })
      .expect(403);
  });

  it('con RESET_MASTER_PASSWORD vuelve a la inicial y exige cambiarla', async () => {
    await seed(prisma, true);

    const carla = await register(app, 'carla');
    const res = await http
      .post('/api/v1/me/elevate')
      .set(bearer(carla))
      .send({ masterPassword: 'Master Password' })
      .expect(200);
    expect(res.body.mustChangeMasterPassword).toBe(true);
  });
});
