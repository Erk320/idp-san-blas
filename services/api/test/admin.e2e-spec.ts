import { INestApplication } from '@nestjs/common';
import { AddressInfo } from 'net';
import request from 'supertest';
import { bearer, createApp, register, resetDatabase, Session } from './helpers';
import { SseClient } from './sse-client';

describe('Administración: aprobación, sesiones, papelera y auditoría (e2e)', () => {
  let app: INestApplication;
  let api: ReturnType<typeof request>;
  let port: number;
  let admin: Session;
  let musician: Session;
  const streams: SseClient[] = [];

  const stream = async (s: Session) => {
    const client = new SseClient();
    streams.push(client);
    await client.open(port, s.accessToken);
    await client.waitFor((e) => e.type === 'ready');
    return client;
  };

  const audit = async () =>
    (await api.get('/api/v1/admin/audit').set(bearer(admin)).expect(200)).body.items as {
      action: string;
      target: string;
      targetLabel: string | null;
    }[];

  beforeAll(async () => {
    await resetDatabase();
    app = await createApp();
    await app.listen(0, '127.0.0.1');
    port = (app.getHttpServer().address() as AddressInfo).port;
    api = request(app.getHttpServer());
    admin = await register(app, 'director');
    musician = await register(app, 'musico');
    await api
      .post('/api/v1/me/elevate')
      .set(bearer(admin))
      .send({ masterPassword: 'Master Password' })
      .expect(200);
    await api
      .patch('/api/v1/admin/master-password')
      .set(bearer(admin))
      .send({ newMasterPassword: 'ClaveDelEquipo2026' })
      .expect(204);
  });

  afterAll(async () => {
    streams.forEach((s) => s.close());
    await app.close();
  });

  describe('aprobación de cuentas nuevas', () => {
    it('una cuenta nueva queda pendiente y no ve el contenido del equipo', async () => {
      const adminStream = await stream(admin);
      const nuevo = await register(app, 'nuevo', { approve: false });
      expect(nuevo.user?.status).toBe('pending');

      for (const path of ['/api/v1/songs', '/api/v1/setlists', '/api/v1/announcements']) {
        const res = await api.get(path).set(bearer(nuevo)).expect(403);
        expect(res.body.code).toBe('CUENTA_PENDIENTE');
      }
      const me = await api.get('/api/v1/me').set(bearer(nuevo)).expect(200);
      expect(me.body.user ?? me.body).toMatchObject({ status: 'pending' });

      // Los admins se enteran en vivo; los músicos no.
      await adminStream.waitFor(
        (e) => e.type === 'users' && (e.data as { userId: string }).userId === nuevo.id,
      );
      const list = await api.get('/api/v1/users').set(bearer(admin)).expect(200);
      expect(list.body[0]).toMatchObject({ username: 'nuevo', status: 'pending' });
    });

    it('un músico no puede aprobar y no recibe avisos de cuentas', async () => {
      const musicianStream = await stream(musician);
      const other = await register(app, 'otro', { approve: false });
      const res = await api
        .patch(`/api/v1/users/${other.id}/status`)
        .set(bearer(musician))
        .send({ status: 'active' })
        .expect(403);
      expect(res.body.code).toBe('SIN_PERMISO');
      await api
        .post('/api/v1/comments')
        .set(bearer(admin))
        .send({ targetType: 'day', targetId: '2026-12-13', body: 'marca' })
        .expect(201);
      await musicianStream.waitFor((e) => e.type === 'comment');
      expect(musicianStream.events.some((e) => e.type === 'users')).toBe(false);
    });

    it('el admin aprueba y la cuenta pendiente se entera en vivo', async () => {
      const pendiente = await register(app, 'pendiente', { approve: false });
      const pendingStream = await stream(pendiente);

      // Mientras espera, no recibe nada del equipo.
      await api
        .post('/api/v1/comments')
        .set(bearer(admin))
        .send({ targetType: 'day', targetId: '2026-12-13', body: 'secreto' })
        .expect(201);

      const res = await api
        .patch(`/api/v1/users/${pendiente.id}/status`)
        .set(bearer(admin))
        .send({ status: 'active' })
        .expect(200);
      expect(res.body.status).toBe('active');
      await pendingStream.waitFor(
        (e) => e.type === 'session' && (e.data as { userId: string }).userId === pendiente.id,
      );
      expect(pendingStream.events.some((e) => e.type === 'comment')).toBe(false);
      await waitUntil(() => pendingStream.ended);

      await api.get('/api/v1/songs').set(bearer(pendiente)).expect(200);
      const entry = (await audit()).find((a) => a.action === 'user.approve');
      expect(entry).toMatchObject({
        target: `user:${pendiente.id}`,
        targetLabel: 'PENDIENTE (@pendiente)',
      });
    });

    it('con la Master Password una cuenta pendiente queda aprobada y admin', async () => {
      const primera = await register(app, 'primera', { approve: false });
      const res = await api
        .post('/api/v1/me/elevate')
        .set(bearer(primera))
        .send({ masterPassword: 'ClaveDelEquipo2026' })
        .expect(200);
      expect(res.body.user).toMatchObject({ role: 'admin', status: 'active' });
      await api.get('/api/v1/users').set(bearer(primera)).expect(200);
    });

    it('no se puede volver a poner una cuenta como pendiente', async () => {
      const res = await api
        .patch(`/api/v1/users/${musician.id}/status`)
        .set(bearer(admin))
        .send({ status: 'pending' })
        .expect(400);
      expect(res.body.code).toBe('SOLICITUD_INVALIDA');
    });

    it('una cuenta pendiente puede cerrar sesión', async () => {
      const s = await register(app, 'salir', { approve: false });
      await api.post('/api/v1/auth/logout').set(bearer(s)).expect(204);
    });
  });

  describe('sesiones', () => {
    it('un usuario deshabilitado pierde la sesión de inmediato (criterio de la fase)', async () => {
      const victim = await register(app, 'saliente');
      const victimStream = await stream(victim);
      await api.get('/api/v1/songs').set(bearer(victim)).expect(200);

      await api
        .patch(`/api/v1/users/${victim.id}/status`)
        .set(bearer(admin))
        .send({ status: 'disabled' })
        .expect(200);

      // Aviso en vivo y el stream se cierra.
      await victimStream.waitFor(
        (e) => e.type === 'session' && (e.data as { userId: string }).userId === victim.id,
      );
      await waitUntil(() => victimStream.ended);

      // El token que tenía ya no sirve, ni para renovar ni para volver a conectarse.
      const res = await api.get('/api/v1/songs').set(bearer(victim)).expect(401);
      expect(res.body.code).toBe('SESION_INVALIDA');
      await api
        .post('/api/v1/auth/refresh')
        .send({ refreshToken: victim.refreshToken })
        .expect(401);
      const login = await api
        .post('/api/v1/auth/login')
        .send({ username: 'saliente', password: 'clave-segura-123' })
        .expect(403);
      expect(login.body.code).toBe('CUENTA_DESHABILITADA');
      const again = new SseClient();
      streams.push(again);
      await again.open(port, victim.accessToken);
      expect(again.status).toBe(401);
    });

    it('al quitarle el rol de admin, su app se entera y reconecta sin permisos', async () => {
      const second = await register(app, 'segundo');
      await api
        .post('/api/v1/me/elevate')
        .set(bearer(second))
        .send({ masterPassword: 'ClaveDelEquipo2026' })
        .expect(200);
      const secondStream = await stream(second);
      await api
        .patch(`/api/v1/users/${second.id}/role`)
        .set(bearer(admin))
        .send({ role: 'user' })
        .expect(200);
      await secondStream.waitFor((e) => e.type === 'session');
      await api.get('/api/v1/users').set(bearer(second)).expect(403);
      await api.get('/api/v1/songs').set(bearer(second)).expect(200);
    });
  });

  describe('papelera de alabanzas', () => {
    it('lista lo quitado y lo restaura a la biblioteca', async () => {
      const id = (
        await api
          .post('/api/v1/songs')
          .set(bearer(admin))
          .send({ title: 'Vieja canción', originalKey: 'D', content: '[D]Vieja' })
          .expect(201)
      ).body.id;
      await api.delete(`/api/v1/songs/${id}`).set(bearer(admin)).expect(204);

      const trash = await api.get('/api/v1/songs/trash').set(bearer(admin)).expect(200);
      expect(trash.body).toEqual([
        expect.objectContaining({ id, title: 'Vieja canción', deletedAt: expect.any(String) }),
      ]);
      await api.get('/api/v1/songs/trash').set(bearer(musician)).expect(403);
      await api.post(`/api/v1/songs/${id}/restore`).set(bearer(musician)).expect(403);

      const restored = await api.post(`/api/v1/songs/${id}/restore`).set(bearer(admin)).expect(200);
      expect(restored.body).toMatchObject({ id, title: 'Vieja canción' });
      const songs = await api.get('/api/v1/songs').set(bearer(musician)).expect(200);
      expect(songs.body.map((s: { id: string }) => s.id)).toContain(id);
      expect((await api.get('/api/v1/songs/trash').set(bearer(admin))).body).toEqual([]);

      const again = await api.post(`/api/v1/songs/${id}/restore`).set(bearer(admin)).expect(404);
      expect(again.body.code).toBe('ALABANZA_NO_ENCONTRADA');

      const actions = (await audit()).filter((a) => a.target === `song:${id}`);
      expect(actions.map((a) => a.action).sort()).toEqual([
        'song.create',
        'song.delete',
        'song.restore',
      ]);
      expect(actions.every((a) => a.targetLabel === 'Vieja canción')).toBe(true);
    });
  });

  describe('auditoría', () => {
    it('muestra nombres legibles y pagina', async () => {
      const items = await audit();
      expect(items.find((a) => a.action === 'master_password.change')?.targetLabel).toBeNull();
      const page = await api
        .get('/api/v1/admin/audit')
        .query({ limit: 2 })
        .set(bearer(admin))
        .expect(200);
      expect(page.body.items).toHaveLength(2);
      const next = await api
        .get('/api/v1/admin/audit')
        .query({ limit: 2, cursor: page.body.nextCursor })
        .set(bearer(admin))
        .expect(200);
      expect(next.body.items[0].id).not.toBe(page.body.items[1].id);
    });
  });
});

async function waitUntil(check: () => boolean, ms = 3000) {
  const start = Date.now();
  while (!check()) {
    if (Date.now() - start > ms) throw new Error('Tiempo de espera agotado');
    await new Promise((r) => setTimeout(r, 20));
  }
}
