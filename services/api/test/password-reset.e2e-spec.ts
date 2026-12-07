import { INestApplication } from '@nestjs/common';
import { AddressInfo } from 'net';
import request from 'supertest';
import { bearer, createApp, register, resetDatabase, Session } from './helpers';
import { SseClient } from './sse-client';

describe('Restablecer contraseña (e2e)', () => {
  let app: INestApplication;
  let api: ReturnType<typeof request>;
  let port: number;
  let admin: Session;
  const streams: SseClient[] = [];

  const users = async () =>
    (await api.get('/api/v1/users').set(bearer(admin)).expect(200)).body as {
      id: string;
      username: string;
      resetRequested: boolean;
      resetCodeExpiresAt: string | null;
    }[];
  const resetFor = async (id: string) =>
    (await api.post(`/api/v1/users/${id}/password-reset`).set(bearer(admin)).expect(200)).body as {
      code: string;
      expiresAt: string;
    };
  const confirm = (username: string, code: string, newPassword = 'nueva-clave-456') =>
    api.post('/api/v1/auth/password-reset/confirm').send({ username, code, newPassword });
  const login = (username: string, password: string) =>
    api.post('/api/v1/auth/login').send({ username, password });

  beforeAll(async () => {
    await resetDatabase();
    app = await createApp();
    await app.listen(0, '127.0.0.1');
    port = (app.getHttpServer().address() as AddressInfo).port;
    api = request(app.getHttpServer());
    admin = await register(app, 'director');
    await api
      .post('/api/v1/me/elevate')
      .set(bearer(admin))
      .send({ masterPassword: 'Master Password' })
      .expect(200);
  });

  afterAll(async () => {
    streams.forEach((s) => s.close());
    await app.close();
  });

  it('el usuario pide ayuda y el admin lo ve en vivo; la respuesta no revela si el ID existe', async () => {
    const ana = await register(app, 'ana');
    const adminStream = new SseClient();
    streams.push(adminStream);
    await adminStream.open(port, admin.accessToken);
    await adminStream.waitFor((e) => e.type === 'ready');

    for (const username of ['ana', 'no.existe']) {
      await api.post('/api/v1/auth/password-reset/request').send({ username }).expect(204);
    }
    await adminStream.waitFor(
      (e) =>
        e.type === 'users' &&
        (e.data as { action: string; userId: string }).action === 'reset_requested' &&
        (e.data as { userId: string }).userId === ana.id,
    );
    const list = await users();
    expect(list.find((u) => u.username === 'ana')).toMatchObject({ resetRequested: true });
    expect(list[0].username).toBe('ana'); // los pedidos van arriba

    // Pedirlo otra vez no duplica avisos; el admin puede descartarlo.
    await api.post('/api/v1/auth/password-reset/request').send({ username: 'ana' }).expect(204);
    await api
      .delete(`/api/v1/users/${ana.id}/password-reset-request`)
      .set(bearer(admin))
      .expect(204);
    expect((await users()).find((u) => u.username === 'ana')?.resetRequested).toBe(false);
  });

  it('el admin genera un código: cierra sus sesiones y el usuario elige otra contraseña', async () => {
    const luis = await register(app, 'luis');
    const luisStream = new SseClient();
    streams.push(luisStream);
    await luisStream.open(port, luis.accessToken);
    await luisStream.waitFor((e) => e.type === 'ready');
    await api.post('/api/v1/auth/password-reset/request').send({ username: 'luis' }).expect(204);

    const { code, expiresAt } = await resetFor(luis.id);
    expect(code).toMatch(/^[A-Z2-9]{3}-[A-Z2-9]{3}$/);
    expect(new Date(expiresAt).getTime()).toBeGreaterThan(Date.now() + 23 * 3600_000);
    const row = (await users()).find((u) => u.username === 'luis');
    expect(row).toMatchObject({ resetRequested: false, resetCodeExpiresAt: expiresAt });

    // Sus sesiones se cierran al instante.
    await luisStream.waitFor((e) => e.type === 'session');
    await api.get('/api/v1/songs').set(bearer(luis)).expect(401);

    // Código mal escrito → error; en minúsculas y sin guion → vale.
    const bad = await confirm('luis', 'AAA-AAA').expect(400);
    expect(bad.body.code).toBe('CODIGO_INVALIDO');
    const ok = await confirm('luis', code.toLowerCase().replace('-', ' ')).expect(200);
    expect(ok.body.user).toMatchObject({ username: 'luis', status: 'active' });
    await api
      .get('/api/v1/songs')
      .set(bearer({ ...luis, accessToken: ok.body.accessToken }))
      .expect(200);

    // Un solo uso; la contraseña vieja ya no sirve y la nueva sí.
    await confirm('luis', code).expect(400);
    await login('luis', 'clave-segura-123').expect(401);
    await login('luis', 'nueva-clave-456').expect(200);
    expect((await users()).find((u) => u.username === 'luis')?.resetCodeExpiresAt).toBeNull();

    const audit = await api.get('/api/v1/admin/audit').set(bearer(admin)).expect(200);
    expect(audit.body.items[0]).toMatchObject({
      action: 'user.password_reset',
      target: `user:${luis.id}`,
    });
  });

  it('cinco intentos fallidos anulan el código', async () => {
    const eva = await register(app, 'eva');
    const { code } = await resetFor(eva.id);
    for (let i = 0; i < 5; i++) await confirm('eva', 'ZZZ-ZZZ').expect(400);
    const res = await confirm('eva', code).expect(400);
    expect(res.body.code).toBe('CODIGO_INVALIDO');
  });

  it('valida permisos y datos', async () => {
    const bob = await register(app, 'bob');
    const denied = await api
      .post(`/api/v1/users/${admin.id}/password-reset`)
      .set(bearer(bob))
      .expect(403);
    expect(denied.body.code).toBe('SIN_PERMISO');
    // Un admin no restablece la suya (para eso está "Cambiar contraseña").
    await api.post(`/api/v1/users/${admin.id}/password-reset`).set(bearer(admin)).expect(403);
    // Sin código vigente o con contraseña corta.
    expect((await confirm('bob', 'ABC-DEF').expect(400)).body.code).toBe('CODIGO_INVALIDO');
    const { code } = await resetFor(bob.id);
    expect((await confirm('bob', code, 'corta').expect(400)).body.code).toBe('SOLICITUD_INVALIDA');
    // Cuenta deshabilitada: el código no le abre la puerta.
    await api
      .patch(`/api/v1/users/${bob.id}/status`)
      .set(bearer(admin))
      .send({ status: 'disabled' })
      .expect(200);
    expect((await confirm('bob', code).expect(403)).body.code).toBe('CUENTA_DESHABILITADA');
  });
});
