import { INestApplication } from '@nestjs/common';
import { AddressInfo } from 'net';
import request from 'supertest';
import { bearer, createApp, register, resetDatabase, Session } from './helpers';
import { SseClient } from './sse-client';

type Sync = {
  serverTime: string;
  full: boolean;
  songs: { id: string; title: string; content: string }[];
  deletedSongIds: string[];
  setlists: { id: string; name: string; items: { song: { id: string } }[] }[];
  deletedSetlistIds: string[];
  events: { id: string; date: string; setlist: { id: string } | null }[];
  deletedEventIds: string[];
};

describe('Sincronización para usar sin señal (e2e)', () => {
  let app: INestApplication;
  let api: ReturnType<typeof request>;
  let port: number;
  let admin: Session;
  let bob: Session;
  const streams: SseClient[] = [];

  const sync = async (since?: string) =>
    (
      await api
        .get('/api/v1/sync')
        .query(since ? { since } : {})
        .set(bearer(bob))
        .expect(200)
    ).body as Sync;
  const song = async (title: string) =>
    (
      await api
        .post('/api/v1/songs')
        .set(bearer(admin))
        .send({ title, originalKey: 'G', content: `[G]${title}` })
        .expect(201)
    ).body.id as string;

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
  });

  afterAll(async () => {
    streams.forEach((s) => s.close());
    await app.close();
  });

  it('la primera vez envía todo; luego solo los cambios y lo borrado', async () => {
    const a = await song('Alabanza A');
    const b = await song('Alabanza B');
    const trashed = await song('Vieja');
    await api.delete(`/api/v1/songs/${trashed}`).set(bearer(admin)).expect(204);
    const setlist = (
      await api
        .post('/api/v1/setlists')
        .set(bearer(admin))
        .send({
          name: 'Domingo',
          items: [{ songId: a }, { songId: b, keyOverride: 'A' }],
          event: { date: '2026-12-13', title: 'Culto dominical' },
        })
        .expect(201)
    ).body;

    // Lo anterior queda fuera del margen de 5 s que reenvía lo más reciente.
    await new Promise((r) => setTimeout(r, 5_100));
    const first = await sync();
    expect(first.full).toBe(true);
    expect(first.songs.map((s) => s.title)).toEqual(['Alabanza A', 'Alabanza B']);
    expect(first.songs[0].content).toBe('[G]Alabanza A');
    expect(first.setlists).toEqual([
      expect.objectContaining({ id: setlist.id, name: 'Domingo', items: expect.any(Array) }),
    ]);
    expect(first.events).toEqual([
      expect.objectContaining({
        date: '2026-12-13',
        setlist: expect.objectContaining({ id: setlist.id }),
      }),
    ]);

    // Nada cambió: la respuesta llega vacía.
    const quiet = await sync(first.serverTime);
    expect(quiet).toMatchObject({ full: false, songs: [], setlists: [], events: [] });

    // Cambios: edición, papelera, setlist borrado (su evento queda sin setlist), evento borrado.
    await api
      .patch(`/api/v1/songs/${a}`)
      .set(bearer(admin))
      .send({ title: 'A editada' })
      .expect(200);
    await api.delete(`/api/v1/songs/${b}`).set(bearer(admin)).expect(204);
    const other = (
      await api
        .post('/api/v1/calendar/events')
        .set(bearer(admin))
        .send({ date: '2026-12-20', title: 'Ensayo' })
        .expect(201)
    ).body.id;
    await api.delete(`/api/v1/calendar/events/${other}`).set(bearer(admin)).expect(204);
    await api.delete(`/api/v1/setlists/${setlist.id}`).set(bearer(admin)).expect(204);

    const delta = await sync(quiet.serverTime);
    expect(delta.full).toBe(false);
    expect(delta.songs.map((s) => s.title)).toEqual(['A editada']);
    expect(delta.deletedSongIds).toEqual([b]);
    expect(delta.deletedSetlistIds).toEqual([setlist.id]);
    expect(delta.deletedEventIds).toEqual([other]);
    expect(delta.events).toEqual([
      expect.objectContaining({ id: first.events[0].id, setlist: null }),
    ]);
  }, 20_000);

  it('avisa en vivo a los teléfonos que hay cambios', async () => {
    const s = new SseClient();
    streams.push(s);
    await s.open(port, bob.accessToken);
    await s.waitFor((e) => e.type === 'ready');
    await song('Nueva');
    await s.waitFor((e) => e.type === 'sync' && (e.data as { entity: string }).entity === 'song');
  });

  it('exige sesión aprobada y una fecha válida', async () => {
    await api.get('/api/v1/sync').expect(401);
    const pending = await register(app, 'pendiente', { approve: false });
    expect((await api.get('/api/v1/sync').set(bearer(pending)).expect(403)).body.code).toBe(
      'CUENTA_PENDIENTE',
    );
    const res = await api.get('/api/v1/sync').query({ since: 'ayer' }).set(bearer(bob)).expect(400);
    expect(res.body.code).toBe('SOLICITUD_INVALIDA');
  });
});
