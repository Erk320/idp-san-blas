import { INestApplication } from '@nestjs/common';
import { randomUUID } from 'crypto';
import { AddressInfo } from 'net';
import request from 'supertest';
import { bearer, createApp, register, resetDatabase, Session } from './helpers';
import { SseClient } from './sse-client';

describe('Comentarios, comunicados y tiempo real (e2e)', () => {
  let app: INestApplication;
  let api: ReturnType<typeof request>;
  let port: number;
  let admin: Session;
  let bob: Session;
  let songId: string;
  let setlistId: string;
  const streams: SseClient[] = [];

  const stream = async (s?: Session) => {
    const client = new SseClient();
    streams.push(client);
    await client.open(port, s?.accessToken);
    return client;
  };

  const post = (s: Session, body: object) => api.post('/api/v1/comments').set(bearer(s)).send(body);

  beforeAll(async () => {
    await resetDatabase();
    app = await createApp();
    await app.listen(0, '127.0.0.1');
    port = (app.getHttpServer().address() as AddressInfo).port;
    api = request(app.getHttpServer());
    admin = await register(app, 'director');
    bob = await register(app, 'bob');
    await api
      .post('/api/v1/me/elevate')
      .set(bearer(admin))
      .send({ masterPassword: 'Master Password' })
      .expect(200);
    songId = (
      await api
        .post('/api/v1/songs')
        .set(bearer(admin))
        .send({ title: 'Cuán grande es Él', originalKey: 'G', content: '[G]Cuán grande' })
        .expect(201)
    ).body.id;
    setlistId = (
      await api.post('/api/v1/setlists').set(bearer(admin)).send({ name: 'Domingo' }).expect(201)
    ).body.id;
  });

  afterAll(async () => {
    streams.forEach((s) => s.close());
    await app.close();
  });

  describe('tiempo real', () => {
    it('el stream exige sesión', async () => {
      const anon = await stream();
      expect(anon.status).toBe(401);
    });

    it('dos usuarios ven el mismo comentario sin recargar (criterio de la fase)', async () => {
      const bobStream = await stream(bob);
      const adminStream = await stream(admin);
      await bobStream.waitFor((e) => e.type === 'ready');
      await adminStream.waitFor((e) => e.type === 'ready');

      const res = await post(admin, {
        targetType: 'song',
        targetId: songId,
        body: '¿La bajamos un tono?',
      }).expect(201);

      for (const s of [bobStream, adminStream]) {
        const event = await s.waitFor(
          (e) =>
            e.type === 'comment' &&
            (e.data as { comment: { id: string } }).comment.id === res.body.id,
        );
        expect(event.data).toMatchObject({
          action: 'created',
          comment: {
            targetType: 'song',
            targetId: songId,
            body: '¿La bajamos un tono?',
            author: { username: 'director', deleted: false },
          },
        });
      }
    });
  });

  describe('comentarios', () => {
    it('lista del más nuevo al más antiguo, paginada con cursor', async () => {
      for (const body of ['uno', 'dos', 'tres']) {
        await post(bob, { targetType: 'setlist', targetId: setlistId, body }).expect(201);
      }
      const first = await api
        .get('/api/v1/comments')
        .query({ targetType: 'setlist', targetId: setlistId, limit: 2 })
        .set(bearer(bob))
        .expect(200);
      expect(first.body.items.map((c: { body: string }) => c.body)).toEqual(['tres', 'dos']);
      expect(first.body.nextCursor).toBe(first.body.items[1].id);

      const second = await api
        .get('/api/v1/comments')
        .query({
          targetType: 'setlist',
          targetId: setlistId,
          limit: 2,
          cursor: first.body.nextCursor,
        })
        .set(bearer(bob))
        .expect(200);
      expect(second.body.items.map((c: { body: string }) => c.body)).toEqual(['uno']);
      expect(second.body.nextCursor).toBeNull();
    });

    it('reenviar con el mismo clientId no duplica (outbox)', async () => {
      const clientId = randomUUID();
      const body = { targetType: 'day', targetId: '2026-12-13', body: 'Llego tarde', clientId };
      const a = await post(bob, body).expect(201);
      const b = await post(bob, body).expect(201);
      expect(b.body.id).toBe(a.body.id);
      expect(a.body.clientId).toBe(clientId);
      const list = await api
        .get('/api/v1/comments')
        .query({ targetType: 'day', targetId: '2026-12-13' })
        .set(bearer(admin))
        .expect(200);
      expect(list.body.items).toHaveLength(1);
    });

    it('el autor edita el suyo; los demás no', async () => {
      const c = await post(bob, { targetType: 'song', targetId: songId, body: 'Hola' }).expect(201);
      expect(c.body.editedAt).toBeNull();
      const denied = await api
        .patch(`/api/v1/comments/${c.body.id}`)
        .set(bearer(admin))
        .send({ body: 'Cambiado' })
        .expect(403);
      expect(denied.body.code).toBe('SIN_PERMISO');
      const edited = await api
        .patch(`/api/v1/comments/${c.body.id}`)
        .set(bearer(bob))
        .send({ body: ' Hola a todos ' })
        .expect(200);
      expect(edited.body).toMatchObject({ body: 'Hola a todos' });
      expect(edited.body.editedAt).not.toBeNull();
    });

    it('el autor borra el suyo; un admin borra cualquiera y queda en la auditoría', async () => {
      const mine = await post(admin, { targetType: 'song', targetId: songId, body: 'x' }).expect(
        201,
      );
      const denied = await api
        .delete(`/api/v1/comments/${mine.body.id}`)
        .set(bearer(bob))
        .expect(403);
      expect(denied.body.code).toBe('SIN_PERMISO');
      await api.delete(`/api/v1/comments/${mine.body.id}`).set(bearer(admin)).expect(204);

      const bobs = await post(bob, { targetType: 'song', targetId: songId, body: 'y' }).expect(201);
      const bobStream = await stream(bob);
      await bobStream.waitFor((e) => e.type === 'ready');
      await api.delete(`/api/v1/comments/${bobs.body.id}`).set(bearer(admin)).expect(204);
      await bobStream.waitFor(
        (e) =>
          e.type === 'comment' &&
          (e.data as { action: string; comment: { id: string } }).action === 'deleted' &&
          (e.data as { comment: { id: string } }).comment.id === bobs.body.id,
      );

      const list = await api
        .get('/api/v1/comments')
        .query({ targetType: 'song', targetId: songId })
        .set(bearer(bob))
        .expect(200);
      const ids = list.body.items.map((c: { id: string }) => c.id);
      expect(ids).not.toContain(mine.body.id);
      expect(ids).not.toContain(bobs.body.id);

      const audit = await api.get('/api/v1/admin/audit').set(bearer(admin)).expect(200);
      const targets = audit.body.items
        .filter((i: { action: string }) => i.action === 'comment.delete')
        .map((i: { target: string }) => i.target);
      expect(targets).toEqual([`comment:${bobs.body.id}`]);

      await api.delete(`/api/v1/comments/${bobs.body.id}`).set(bearer(admin)).expect(404);
    });

    it('valida la conversación y el texto', async () => {
      const cases: [object, number, string][] = [
        [{ targetType: 'day', targetId: '2026-02-30', body: 'x' }, 400, 'DIA_INVALIDO'],
        [
          { targetType: 'setlist', targetId: randomUUID(), body: 'x' },
          404,
          'SETLIST_NO_ENCONTRADO',
        ],
        [{ targetType: 'song', targetId: 'no-es-uuid', body: 'x' }, 404, 'ALABANZA_NO_ENCONTRADA'],
        [{ targetType: 'grupo', targetId: '1', body: 'x' }, 400, 'SOLICITUD_INVALIDA'],
        [{ targetType: 'song', targetId: songId, body: '   ' }, 400, 'SOLICITUD_INVALIDA'],
        [
          { targetType: 'song', targetId: songId, body: 'x'.repeat(2001) },
          400,
          'SOLICITUD_INVALIDA',
        ],
      ];
      for (const [body, status, code] of cases) {
        const res = await post(bob, body).expect(status);
        expect(res.body.code).toBe(code);
      }
    });

    it('no se comenta una alabanza en la papelera, pero su historial se puede leer', async () => {
      const trashed = (
        await api
          .post('/api/v1/songs')
          .set(bearer(admin))
          .send({ title: 'Vieja', originalKey: 'C', content: '[C]Vieja' })
          .expect(201)
      ).body.id;
      await post(bob, { targetType: 'song', targetId: trashed, body: 'antes' }).expect(201);
      await api.delete(`/api/v1/songs/${trashed}`).set(bearer(admin)).expect(204);
      const res = await post(bob, { targetType: 'song', targetId: trashed, body: 'x' }).expect(404);
      expect(res.body.code).toBe('ALABANZA_NO_ENCONTRADA');
      const list = await api
        .get('/api/v1/comments')
        .query({ targetType: 'song', targetId: trashed })
        .set(bearer(bob))
        .expect(200);
      expect(list.body.items).toHaveLength(1);
    });
  });

  describe('no leídos por conversación', () => {
    it('cuenta los comentarios de otros hasta abrir el chat', async () => {
      const id = (
        await api.post('/api/v1/setlists').set(bearer(admin)).send({ name: 'Ensayo' }).expect(201)
      ).body.id;
      const unread = async (s: Session) =>
        (
          await api
            .get('/api/v1/comments/unread')
            .query({ targetType: 'setlist' })
            .set(bearer(s))
            .expect(200)
        ).body.find((u: { targetId: string }) => u.targetId === id)?.count ?? 0;
      const read = (s: Session) =>
        api
          .post('/api/v1/comments/read')
          .set(bearer(s))
          .send({ targetType: 'setlist', targetId: id })
          .expect(204);

      await post(admin, { targetType: 'setlist', targetId: id, body: 'uno' }).expect(201);
      await post(admin, { targetType: 'setlist', targetId: id, body: 'dos' }).expect(201);
      expect(await unread(bob)).toBe(2);
      expect(await unread(admin)).toBe(0); // los propios no cuentan

      await read(bob);
      expect(await unread(bob)).toBe(0);
      await read(bob); // marcar dos veces no falla

      await new Promise((r) => setTimeout(r, 5));
      const tres = await post(admin, { targetType: 'setlist', targetId: id, body: 'tres' }).expect(
        201,
      );
      expect(await unread(bob)).toBe(1);
      await api.delete(`/api/v1/comments/${tres.body.id}`).set(bearer(admin)).expect(204);
      expect(await unread(bob)).toBe(0); // los borrados no cuentan

      const bad = await api
        .post('/api/v1/comments/read')
        .set(bearer(bob))
        .send({ targetType: 'setlist', targetId: randomUUID() })
        .expect(404);
      expect(bad.body.code).toBe('SETLIST_NO_ENCONTRADO');
      await api
        .get('/api/v1/comments/unread')
        .query({ targetType: 'grupo' })
        .set(bearer(bob))
        .expect(400);
    });
  });

  describe('chat general del equipo', () => {
    it('todos escriben y leen en "general", llega en vivo y cuenta no leídos', async () => {
      const bobStream = await stream(bob);
      const sent = await post(admin, {
        targetType: 'team',
        targetId: 'general',
        body: 'Ensayo el sábado',
      }).expect(201);
      await bobStream.waitFor(
        (e) =>
          e.type === 'comment' &&
          (e.data as { comment: { id: string } }).comment.id === sent.body.id,
      );
      await post(bob, { targetType: 'team', targetId: 'general', body: 'Ahí estaré' }).expect(201);

      const page = await api
        .get('/api/v1/comments')
        .query({ targetType: 'team', targetId: 'general' })
        .set(bearer(bob))
        .expect(200);
      expect(page.body.items.map((c: { body: string }) => c.body)).toEqual([
        'Ahí estaré',
        'Ensayo el sábado',
      ]);

      const unread = await api
        .get('/api/v1/comments/unread')
        .query({ targetType: 'team' })
        .set(bearer(bob))
        .expect(200);
      expect(unread.body).toEqual([{ targetId: 'general', count: 1 }]);
      await api
        .post('/api/v1/comments/read')
        .set(bearer(bob))
        .send({ targetType: 'team', targetId: 'general' })
        .expect(204);

      const bad = await post(bob, { targetType: 'team', targetId: 'otro', body: 'hola' }).expect(
        404,
      );
      expect(bad.body.code).toBe('CONVERSACION_NO_ENCONTRADA');
    });
  });

  describe('comunicados', () => {
    it('solo un admin publica', async () => {
      const res = await api
        .post('/api/v1/announcements')
        .set(bearer(bob))
        .send({ title: 'Hola', body: 'Texto' })
        .expect(403);
      expect(res.body.code).toBe('SIN_PERMISO');
    });

    it('cuenta no leídos, avisa en vivo y se apaga al leer', async () => {
      const bobStream = await stream(bob);
      await bobStream.waitFor((e) => e.type === 'ready');
      const created = await api
        .post('/api/v1/announcements')
        .set(bearer(admin))
        .send({ title: ' Ensayo sábado ', body: 'A las 17:00' })
        .expect(201);
      expect(created.body).toMatchObject({
        title: 'Ensayo sábado',
        pinned: false,
        read: true,
        author: { displayName: 'DIRECTOR' },
      });
      await bobStream.waitFor(
        (e) => e.type === 'announcement' && (e.data as { id: string }).id === created.body.id,
      );

      const count = async (s: Session) =>
        (await api.get('/api/v1/announcements/unread-count').set(bearer(s)).expect(200)).body.count;
      expect(await count(bob)).toBe(1);
      expect(await count(admin)).toBe(0);

      const list = await api.get('/api/v1/announcements').set(bearer(bob)).expect(200);
      expect(list.body[0]).toMatchObject({ id: created.body.id, read: false });

      for (let i = 0; i < 2; i++) {
        await api
          .post(`/api/v1/announcements/${created.body.id}/read`)
          .set(bearer(bob))
          .expect(204);
      }
      expect(await count(bob)).toBe(0);
    });

    it('los fijados van primero', async () => {
      await api
        .post('/api/v1/announcements')
        .set(bearer(admin))
        .send({ title: 'Reglamento', body: 'Leer', pinned: true })
        .expect(201);
      await api
        .post('/api/v1/announcements')
        .set(bearer(admin))
        .send({ title: 'Más nuevo', body: 'x' })
        .expect(201);
      const list = await api.get('/api/v1/announcements').set(bearer(bob)).expect(200);
      expect(list.body.map((a: { title: string }) => a.title)).toEqual([
        'Reglamento',
        'Más nuevo',
        'Ensayo sábado',
      ]);
    });

    it('valida el comunicado y el id', async () => {
      const res = await api
        .post('/api/v1/announcements')
        .set(bearer(admin))
        .send({ title: '', body: 'x' })
        .expect(400);
      expect(res.body.code).toBe('SOLICITUD_INVALIDA');
      const missing = await api
        .post(`/api/v1/announcements/${randomUUID()}/read`)
        .set(bearer(bob))
        .expect(404);
      expect(missing.body.code).toBe('COMUNICADO_NO_ENCONTRADO');
    });
  });
});
