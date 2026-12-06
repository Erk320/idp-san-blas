import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { bearer, createApp, register, resetDatabase, Session } from './helpers';

describe('Auth, perfil y permisos (e2e)', () => {
  let app: INestApplication;
  let http: ReturnType<typeof request>;
  let ana: Session;
  let bob: Session;
  const NEW_MASTER = 'NuevaMaster2026';

  beforeAll(async () => {
    await resetDatabase();
    app = await createApp();
    http = request(app.getHttpServer());
  });

  afterAll(async () => {
    await app.close();
  });

  describe('registro e inicio de sesión', () => {
    it('registra usuarios sin exponer la contraseña', async () => {
      const res = await http
        .post('/api/v1/auth/register')
        .send({
          username: 'Ana',
          displayName: 'Ana',
          password: 'clave-segura-123',
          avatarKey: 'guitar_blue',
        })
        .expect(201);
      expect(res.body.user).toMatchObject({
        username: 'ana',
        role: 'user',
        status: 'pending',
        avatarKey: 'guitar_blue',
      });
      expect(res.body.user.passwordHash).toBeUndefined();
      expect(res.body.accessToken).toEqual(expect.any(String));
      ana = { id: res.body.user.id, ...res.body };
      bob = await register(app, 'bob');
    });

    it('rechaza un ID repetido (sin importar mayúsculas)', async () => {
      const res = await http
        .post('/api/v1/auth/register')
        .send({ username: 'ANA', displayName: 'Otra', password: 'clave-segura-123' })
        .expect(409);
      expect(res.body.code).toBe('USUARIO_EN_USO');
    });

    it('valida los datos con mensajes en español', async () => {
      const res = await http
        .post('/api/v1/auth/register')
        .send({ username: 'a', displayName: '', password: 'corta', avatarKey: 'nope' })
        .expect(400);
      expect(res.body.code).toBe('SOLICITUD_INVALIDA');
      expect(res.body.message).toContain('El ID debe tener');
    });

    it('rechaza credenciales incorrectas', async () => {
      const res = await http
        .post('/api/v1/auth/login')
        .send({ username: 'ana', password: 'incorrecta' })
        .expect(401);
      expect(res.body.code).toBe('CREDENCIALES_INVALIDAS');
    });

    it('inicia sesión y renueva tokens con el refresh token', async () => {
      const login = await http
        .post('/api/v1/auth/login')
        .send({ username: 'ana', password: 'clave-segura-123' })
        .expect(200);
      const refreshed = await http
        .post('/api/v1/auth/refresh')
        .send({ refreshToken: login.body.refreshToken })
        .expect(200);
      expect(refreshed.body.accessToken).toEqual(expect.any(String));
      await http.get('/api/v1/me').set(bearer(refreshed.body)).expect(200);
    });

    it('no acepta un access token como refresh token', async () => {
      const res = await http
        .post('/api/v1/auth/refresh')
        .send({ refreshToken: ana.accessToken })
        .expect(401);
      expect(res.body.code).toBe('SESION_INVALIDA');
    });

    it('exige sesión en las rutas protegidas', async () => {
      const res = await http.get('/api/v1/me').expect(401);
      expect(res.body.code).toBe('SESION_INVALIDA');
      await http.get('/api/v1/songs').expect(401);
      await http.get('/api/v1/health').expect(200);
    });
  });

  describe('perfil', () => {
    it('cambia nombre, avatar e ID verificando que esté libre', async () => {
      await http.patch('/api/v1/me').set(bearer(bob)).send({ username: 'ana' }).expect(409);
      const res = await http
        .patch('/api/v1/me')
        .set(bearer(bob))
        .send({ username: 'Bob.Bajo', displayName: 'Bob', avatarKey: 'bass_green' })
        .expect(200);
      expect(res.body).toMatchObject({
        username: 'bob.bajo',
        displayName: 'Bob',
        avatarKey: 'bass_green',
      });
      await http.patch('/api/v1/me').set(bearer(bob)).send({ username: 'bob' }).expect(200);
    });
  });

  describe('Master Password y elevación', () => {
    it('un usuario normal no puede escribir alabanzas ni administrar', async () => {
      const res = await http
        .post('/api/v1/songs')
        .set(bearer(bob))
        .send({ title: 'X', originalKey: 'G', content: '[G]Hola' })
        .expect(403);
      expect(res.body.code).toBe('SIN_PERMISO');
      await http.get('/api/v1/users').set(bearer(bob)).expect(403);
      await http.get('/api/v1/admin/audit').set(bearer(bob)).expect(403);
    });

    it('rechaza una Master Password incorrecta', async () => {
      const res = await http
        .post('/api/v1/me/elevate')
        .set(bearer(ana))
        .send({ masterPassword: 'otra cosa' })
        .expect(403);
      expect(res.body.code).toBe('MASTER_PASSWORD_INCORRECTA');
    });

    it('eleva con la Master Password inicial y exige cambiarla', async () => {
      const res = await http
        .post('/api/v1/me/elevate')
        .set(bearer(ana))
        .send({ masterPassword: 'Master Password' })
        .expect(200);
      expect(res.body.user.role).toBe('admin');
      expect(res.body.mustChangeMasterPassword).toBe(true);

      const me = await http.get('/api/v1/me').set(bearer(ana)).expect(200);
      expect(me.body.mustChangeMasterPassword).toBe(true);
    });

    it('no permite volver a poner la Master Password inicial', async () => {
      const res = await http
        .patch('/api/v1/admin/master-password')
        .set(bearer(ana))
        .send({ newMasterPassword: 'Master Password' })
        .expect(400);
      expect(res.body.code).toBe('MASTER_PASSWORD_INVALIDA');
    });

    it('cambia la Master Password; la inicial deja de funcionar', async () => {
      await http
        .patch('/api/v1/admin/master-password')
        .set(bearer(ana))
        .send({ newMasterPassword: NEW_MASTER })
        .expect(204);
      const me = await http.get('/api/v1/me').set(bearer(ana)).expect(200);
      expect(me.body.mustChangeMasterPassword).toBe(false);

      await http
        .post('/api/v1/me/elevate')
        .set(bearer(bob))
        .send({ masterPassword: 'Master Password' })
        .expect(403);
    });

    it('registra la elevación y el cambio en la auditoría', async () => {
      const res = await http.get('/api/v1/admin/audit').set(bearer(ana)).expect(200);
      const actions = res.body.items.map((i: { action: string }) => i.action);
      expect(actions).toEqual(expect.arrayContaining(['user.elevate', 'master_password.change']));
      expect(res.body.items[0].actor.username).toBe('ana');
    });
  });

  describe('administración de usuarios', () => {
    it('nunca deja la app sin un admin activo', async () => {
      for (const req of [
        http.patch(`/api/v1/users/${ana.id}/role`).set(bearer(ana)).send({ role: 'user' }),
        http.patch(`/api/v1/users/${ana.id}/status`).set(bearer(ana)).send({ status: 'disabled' }),
        http.delete(`/api/v1/users/${ana.id}`).set(bearer(ana)),
      ]) {
        const res = await req.expect(409);
        expect(res.body.code).toBe('ULTIMO_ADMIN');
      }
    });

    it('no permite ascender a admin sin Master Password', async () => {
      await http
        .patch(`/api/v1/users/${bob.id}/role`)
        .set(bearer(ana))
        .send({ role: 'admin' })
        .expect(400);
    });

    it('un usuario deshabilitado pierde la sesión de inmediato', async () => {
      await http
        .patch(`/api/v1/users/${bob.id}/status`)
        .set(bearer(ana))
        .send({ status: 'disabled' })
        .expect(200);
      await http.get('/api/v1/me').set(bearer(bob)).expect(401);
      await http.post('/api/v1/auth/refresh').send({ refreshToken: bob.refreshToken }).expect(401);
      const login = await http
        .post('/api/v1/auth/login')
        .send({ username: 'bob', password: 'clave-segura-123' })
        .expect(403);
      expect(login.body.code).toBe('CUENTA_DESHABILITADA');

      await http
        .patch(`/api/v1/users/${bob.id}/status`)
        .set(bearer(ana))
        .send({ status: 'active' })
        .expect(200);
      const again = await http
        .post('/api/v1/auth/login')
        .send({ username: 'bob', password: 'clave-segura-123' })
        .expect(200);
      bob = { id: bob.id, ...again.body };
    });

    it('un admin puede quitar el rol admin a otro', async () => {
      await http
        .post('/api/v1/me/elevate')
        .set(bearer(bob))
        .send({ masterPassword: NEW_MASTER })
        .expect(200);
      // Con dos admins, Ana ya puede quitarse el rol… pero se lo quita a Bob.
      const res = await http
        .patch(`/api/v1/users/${bob.id}/role`)
        .set(bearer(ana))
        .send({ role: 'user' })
        .expect(200);
      expect(res.body.role).toBe('user');
      await http.get('/api/v1/users').set(bearer(bob)).expect(403);
    });

    it('lista usuarios sin datos sensibles', async () => {
      const res = await http.get('/api/v1/users').set(bearer(ana)).expect(200);
      expect(res.body).toHaveLength(2);
      for (const u of res.body) expect(u.passwordHash).toBeUndefined();
    });

    it('eliminar es borrado suave, corta la sesión y libera el ID', async () => {
      await http.delete(`/api/v1/users/${bob.id}`).set(bearer(ana)).expect(204);
      await http.get('/api/v1/me').set(bearer(bob)).expect(401);
      await http
        .post('/api/v1/auth/login')
        .send({ username: 'bob', password: 'clave-segura-123' })
        .expect(401);
      const users = await http.get('/api/v1/users').set(bearer(ana)).expect(200);
      expect(users.body).toHaveLength(1);
      bob = await register(app, 'bob');
    });
  });

  describe('contraseña y cierre de sesión', () => {
    it('pide la contraseña actual y cierra las demás sesiones', async () => {
      const wrong = await http
        .patch('/api/v1/me/password')
        .set(bearer(bob))
        .send({ currentPassword: 'mala', newPassword: 'nueva-clave-456' })
        .expect(400);
      expect(wrong.body.code).toBe('CONTRASENA_ACTUAL_INCORRECTA');

      const res = await http
        .patch('/api/v1/me/password')
        .set(bearer(bob))
        .send({ currentPassword: 'clave-segura-123', newPassword: 'nueva-clave-456' })
        .expect(200);
      await http.get('/api/v1/me').set(bearer(bob)).expect(401);
      await http.get('/api/v1/me').set(bearer(res.body)).expect(200);
      bob = { id: bob.id, ...res.body };
    });

    it('logout invalida los tokens', async () => {
      await http.post('/api/v1/auth/logout').set(bearer(bob)).expect(204);
      await http.get('/api/v1/me').set(bearer(bob)).expect(401);
      await http.post('/api/v1/auth/refresh').send({ refreshToken: bob.refreshToken }).expect(401);
    });
  });
});
