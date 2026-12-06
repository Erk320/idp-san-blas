import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { bearer, createApp, register, resetDatabase, Session } from './helpers';

describe('Setlists y calendario (e2e)', () => {
  let app: INestApplication;
  let http: ReturnType<typeof request>;
  let admin: Session;
  let musician: Session;
  let songA: string;
  let songB: string;
  let setlistId: string;
  let eventId: string;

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
    const song = (title: string, originalKey: string) =>
      http
        .post('/api/v1/songs')
        .set(bearer(admin))
        .send({ title, originalKey, content: `[${originalKey}]${title}` })
        .expect(201)
        .then((r) => r.body.id as string);
    songA = await song('Cuán grande es Él', 'G');
    songB = await song('Alabad', 'Bb');
  });

  afterAll(async () => {
    await app.close();
  });

  it('un setlist creado desde un día queda con source=calendar y su fecha', async () => {
    const res = await http
      .post('/api/v1/setlists')
      .set(bearer(admin))
      .send({
        name: ' Culto dom 14 dic ',
        event: { date: '2026-12-14', title: 'Culto dominical' },
        items: [{ songId: songA, keyOverride: 'A', note: 'Inicio suave' }, { songId: songB }],
      })
      .expect(201);
    expect(res.body).toMatchObject({
      name: 'Culto dom 14 dic',
      source: 'calendar',
      itemCount: 2,
      events: [{ date: '2026-12-14', title: 'Culto dominical' }],
    });
    expect(res.body.items.map((i: { song: { title: string } }) => i.song.title)).toEqual([
      'Cuán grande es Él',
      'Alabad',
    ]);
    expect(res.body.items[0]).toMatchObject({
      position: 0,
      keyOverride: 'A',
      note: 'Inicio suave',
    });
    expect(res.body.items[1]).toMatchObject({ keyOverride: null, song: { originalKey: 'Bb' } });
    setlistId = res.body.id;
    eventId = res.body.events[0].id;

    // Aparece en la pestaña Setlists con su fecha (criterio de la Fase 4)
    const list = await http.get('/api/v1/setlists').set(bearer(musician)).expect(200);
    expect(list.body).toHaveLength(1);
    expect(list.body[0]).toMatchObject({ id: setlistId, events: [{ date: '2026-12-14' }] });
    expect(list.body[0].items).toBeUndefined();

    // Y en el calendario, con el vínculo de vuelta al setlist
    const cal = await http
      .get('/api/v1/calendar')
      .query({ from: '2026-12-01', to: '2026-12-31' })
      .set(bearer(musician))
      .expect(200);
    expect(cal.body).toEqual([
      {
        id: eventId,
        date: '2026-12-14',
        title: 'Culto dominical',
        setlist: { id: setlistId, name: 'Culto dom 14 dic', itemCount: 2 },
      },
    ]);
  });

  it('setlist manual y asignación a un día existente', async () => {
    const manual = await http
      .post('/api/v1/setlists')
      .set(bearer(admin))
      .send({ name: 'Favoritas' })
      .expect(201);
    expect(manual.body).toMatchObject({ source: 'manual', events: [], itemCount: 0 });

    const event = await http
      .post('/api/v1/calendar/events')
      .set(bearer(admin))
      .send({ date: '2026-12-17', title: 'Ensayo', setlistId: manual.body.id })
      .expect(201);
    expect(event.body.setlist.name).toBe('Favoritas');

    // Setlist nuevo para un evento que ya existía: también queda source=calendar.
    const forEvent = await http
      .post('/api/v1/setlists')
      .set(bearer(admin))
      .send({ name: 'Ensayo jueves', eventId: event.body.id })
      .expect(201);
    expect(forEvent.body).toMatchObject({
      source: 'calendar',
      events: [{ id: event.body.id, date: '2026-12-17' }],
    });
    await http.delete(`/api/v1/setlists/${forEvent.body.id}`).set(bearer(admin)).expect(204);
    await http
      .post('/api/v1/setlists')
      .set(bearer(admin))
      .send({ name: 'X', eventId: '7d1b3f3e-1111-4222-8333-444455556666' })
      .expect(404);

    const unlinked = await http
      .patch(`/api/v1/calendar/events/${event.body.id}`)
      .set(bearer(admin))
      .send({ setlistId: null, title: 'Ensayo general' })
      .expect(200);
    expect(unlinked.body).toMatchObject({ setlist: null, title: 'Ensayo general' });

    await http.delete(`/api/v1/calendar/events/${event.body.id}`).set(bearer(admin)).expect(204);
    await http.delete(`/api/v1/setlists/${manual.body.id}`).set(bearer(admin)).expect(204);
  });

  it('reordenar, cambiar tonos y renombrar', async () => {
    const res = await http
      .put(`/api/v1/setlists/${setlistId}/items`)
      .set(bearer(admin))
      .send({
        items: [
          { songId: songB, keyOverride: 'C' },
          { songId: songA, keyOverride: '' },
          { songId: songA, note: 'Repetir al final' },
        ],
      })
      .expect(200);
    expect(
      res.body.items.map(
        (i: { position: number; keyOverride: string | null; song: { title: string } }) => [
          i.position,
          i.song.title,
          i.keyOverride,
        ],
      ),
    ).toEqual([
      [0, 'Alabad', 'C'],
      [1, 'Cuán grande es Él', null],
      [2, 'Cuán grande es Él', null],
    ]);

    const renamed = await http
      .patch(`/api/v1/setlists/${setlistId}`)
      .set(bearer(admin))
      .send({ name: 'Culto especial' })
      .expect(200);
    expect(renamed.body.name).toBe('Culto especial');
  });

  it('valida tonos, fechas, rango y alabanzas', async () => {
    const badKey = await http
      .put(`/api/v1/setlists/${setlistId}/items`)
      .set(bearer(admin))
      .send({ items: [{ songId: songA, keyOverride: 'H' }] })
      .expect(400);
    expect(badKey.body.message).toContain('Tonalidad no válida');

    const missing = await http
      .put(`/api/v1/setlists/${setlistId}/items`)
      .set(bearer(admin))
      .send({ items: [{ songId: '7d1b3f3e-1111-4222-8333-444455556666' }] })
      .expect(400);
    expect(missing.body.code).toBe('ALABANZA_NO_DISPONIBLE');

    const badDate = await http
      .post('/api/v1/calendar/events')
      .set(bearer(admin))
      .send({ date: '2026-02-30', title: 'X' })
      .expect(400);
    expect(badDate.body.message).toContain('Fecha no válida');

    const range = await http
      .get('/api/v1/calendar')
      .query({ from: '2026-12-31', to: '2026-12-01' })
      .set(bearer(musician))
      .expect(400);
    expect(range.body.code).toBe('RANGO_INVALIDO');

    await http
      .post('/api/v1/calendar/events')
      .set(bearer(admin))
      .send({
        date: '2026-12-20',
        title: 'Culto',
        setlistId: '7d1b3f3e-1111-4222-8333-444455556666',
      })
      .expect(404);
  });

  it('una alabanza quitada de la biblioteca sigue en el setlist, marcada', async () => {
    await http.delete(`/api/v1/songs/${songB}`).set(bearer(admin)).expect(204);
    const res = await http.get(`/api/v1/setlists/${setlistId}`).set(bearer(musician)).expect(200);
    expect(res.body.items[0].song).toMatchObject({ title: 'Alabad', deleted: true });

    // Se puede volver a guardar el setlist con ella, pero no agregarla a otro nuevo.
    await http
      .put(`/api/v1/setlists/${setlistId}/items`)
      .set(bearer(admin))
      .send({ items: [{ songId: songA }, { songId: songB }] })
      .expect(200);
    const other = await http
      .post('/api/v1/setlists')
      .set(bearer(admin))
      .send({ name: 'Otro', items: [{ songId: songB }] })
      .expect(400);
    expect(other.body.code).toBe('ALABANZA_NO_DISPONIBLE');
  });

  it('duplicar a otra fecha copia alabanzas y tonos', async () => {
    await http
      .put(`/api/v1/setlists/${setlistId}/items`)
      .set(bearer(admin))
      .send({ items: [{ songId: songA, keyOverride: 'A' }] })
      .expect(200);
    const copy = await http
      .post(`/api/v1/setlists/${setlistId}/duplicate`)
      .set(bearer(admin))
      .send({ event: { date: '2026-12-21', title: 'Culto dominical' } })
      .expect(201);
    expect(copy.body).toMatchObject({
      name: 'Culto especial',
      source: 'calendar',
      events: [{ date: '2026-12-21' }],
      items: [{ keyOverride: 'A', song: { id: songA } }],
    });
    expect(copy.body.id).not.toBe(setlistId);
  });

  it('solo el admin modifica; borrar el setlist deja el día sin setlist', async () => {
    await http.post('/api/v1/setlists').set(bearer(musician)).send({ name: 'X' }).expect(403);
    await http
      .put(`/api/v1/setlists/${setlistId}/items`)
      .set(bearer(musician))
      .send({ items: [] })
      .expect(403);
    await http
      .post('/api/v1/calendar/events')
      .set(bearer(musician))
      .send({ date: '2026-12-14', title: 'X' })
      .expect(403);
    await http.delete(`/api/v1/calendar/events/${eventId}`).set(bearer(musician)).expect(403);

    await http.delete(`/api/v1/setlists/${setlistId}`).set(bearer(admin)).expect(204);
    await http.get(`/api/v1/setlists/${setlistId}`).set(bearer(musician)).expect(404);
    const cal = await http
      .get('/api/v1/calendar')
      .query({ from: '2026-12-14', to: '2026-12-14' })
      .set(bearer(musician))
      .expect(200);
    expect(cal.body[0]).toMatchObject({ id: eventId, setlist: null });
  });
});
