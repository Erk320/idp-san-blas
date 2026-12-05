import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { bearer, createApp, register, resetDatabase, Session } from './helpers';

describe('Alabanzas (e2e)', () => {
  let app: INestApplication;
  let http: ReturnType<typeof request>;
  let admin: Session;
  let musician: Session;
  let songId: string;

  beforeAll(async () => {
    await resetDatabase();
    app = await createApp();
    http = request(app.getHttpServer());
    admin = await register(app, 'director');
    musician = await register(app, 'musico');
    await http
      .post('/api/v1/me/elevate')
      .set(bearer(admin))
      .send({ masterPassword: 'Master Password' })
      .expect(200);
  });

  afterAll(async () => {
    await app.close();
  });

  it('el admin crea alabanzas (etiquetas normalizadas)', async () => {
    const res = await http
      .post('/api/v1/songs')
      .set(bearer(admin))
      .send({
        title: 'Cuán grande es Él',
        author: 'Tradicional',
        originalKey: 'G',
        bpm: 72,
        timeSignature: '4/4',
        content: '{start_of_chorus}\n[G]Mi corazón entona la can[C]ción\n{end_of_chorus}',
        tags: [' Adoración ', 'lenta', 'adoración'],
      })
      .expect(201);
    expect(res.body.tags).toEqual(['adoración', 'lenta']);
    songId = res.body.id;

    await http
      .post('/api/v1/songs')
      .set(bearer(admin))
      .send({ title: 'Alabad', originalKey: 'Bb', content: '[Bb]Alabad', tags: ['rápida'] })
      .expect(201);
  });

  it('valida tonalidad, compás y campos obligatorios', async () => {
    const res = await http
      .post('/api/v1/songs')
      .set(bearer(admin))
      .send({ title: '', originalKey: 'H', timeSignature: 'cuatro', content: 'x' })
      .expect(400);
    expect(res.body.message).toContain('Tonalidad no válida');
  });

  it('todos los usuarios ven y buscan alabanzas', async () => {
    const all = await http.get('/api/v1/songs').set(bearer(musician)).expect(200);
    expect(all.body.map((s: { title: string }) => s.title)).toEqual([
      'Alabad',
      'Cuán grande es Él',
    ]);
    expect(all.body[0].content).toBeUndefined();

    const byLyrics = await http
      .get('/api/v1/songs')
      .query({ q: 'ENTONA la' })
      .set(bearer(musician))
      .expect(200);
    expect(byLyrics.body).toHaveLength(1);
    // Sin tildes y aunque un acorde parta la palabra: "can[C]ción"
    for (const q of ['cancion', 'CUAN grande', 'corazón entona']) {
      const res = await http.get('/api/v1/songs').query({ q }).set(bearer(musician)).expect(200);
      expect(res.body.map((s: { title: string }) => s.title)).toEqual(['Cuán grande es Él']);
    }
    const none = await http.get('/api/v1/songs').query({ q: 'start_of' }).set(bearer(musician));
    expect(none.body).toHaveLength(0);
    const byTag = await http
      .get('/api/v1/songs')
      .query({ tag: 'Rápida' })
      .set(bearer(musician))
      .expect(200);
    expect(byTag.body[0].title).toBe('Alabad');
    const byKey = await http.get('/api/v1/songs?key=G').set(bearer(musician)).expect(200);
    expect(byKey.body[0].title).toBe('Cuán grande es Él');

    const one = await http.get(`/api/v1/songs/${songId}`).set(bearer(musician)).expect(200);
    expect(one.body.content).toContain('[G]Mi corazón');
  });

  it('el usuario normal no puede editar ni borrar', async () => {
    await http.patch(`/api/v1/songs/${songId}`).set(bearer(musician)).send({ bpm: 80 }).expect(403);
    await http.delete(`/api/v1/songs/${songId}`).set(bearer(musician)).expect(403);
  });

  it('el admin edita parcialmente', async () => {
    const res = await http
      .patch(`/api/v1/songs/${songId}`)
      .set(bearer(admin))
      .send({ bpm: 80, originalKey: 'A' })
      .expect(200);
    expect(res.body).toMatchObject({ bpm: 80, originalKey: 'A', title: 'Cuán grande es Él' });
    expect(res.body.searchText).toBeUndefined();

    await http
      .patch(`/api/v1/songs/${songId}`)
      .set(bearer(admin))
      .send({ content: '[A]Santo es el Se[E]ñor' })
      .expect(200);
    const found = await http
      .get('/api/v1/songs')
      .query({ q: 'santo es el senor' })
      .set(bearer(musician))
      .expect(200);
    expect(found.body).toHaveLength(1);
    const old = await http.get('/api/v1/songs').query({ q: 'entona' }).set(bearer(musician));
    expect(old.body).toHaveLength(0);
  });

  it('borrar manda a la papelera: deja de verse para todos', async () => {
    await http.delete(`/api/v1/songs/${songId}`).set(bearer(admin)).expect(204);
    const res = await http.get(`/api/v1/songs/${songId}`).set(bearer(musician)).expect(404);
    expect(res.body.code).toBe('ALABANZA_NO_ENCONTRADA');
    const all = await http.get('/api/v1/songs').set(bearer(musician)).expect(200);
    expect(all.body).toHaveLength(1);
    await http.get('/api/v1/songs/no-es-uuid').set(bearer(musician)).expect(404);
  });
});
