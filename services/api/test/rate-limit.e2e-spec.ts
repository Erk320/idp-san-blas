import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { bearer, createApp, register, resetDatabase } from './helpers';

describe('Límite de intentos de Master Password (e2e)', () => {
  let app: INestApplication;

  beforeAll(async () => {
    await resetDatabase();
    app = await createApp();
  });

  afterAll(async () => {
    await app.close();
  });

  it('bloquea tras 5 intentos en 15 minutos', async () => {
    const http = request(app.getHttpServer());
    const user = await register(app, 'curioso');
    for (let i = 0; i < 5; i++) {
      await http
        .post('/api/v1/me/elevate')
        .set(bearer(user))
        .send({ masterPassword: `intento ${i}` })
        .expect(403);
    }
    const res = await http
      .post('/api/v1/me/elevate')
      .set(bearer(user))
      .send({ masterPassword: 'Master Password' })
      .expect(429);
    expect(res.body.code).toBe('DEMASIADOS_INTENTOS');
  });
});
