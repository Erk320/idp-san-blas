import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { PrismaClient } from '@prisma/client';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/app.setup';
import { seed } from '../src/seed';

export async function createApp(): Promise<INestApplication> {
  const moduleRef = await Test.createTestingModule({ imports: [AppModule] }).compile();
  const app = moduleRef.createNestApplication();
  configureApp(app);
  await app.init();
  return app;
}

/** Vacía todas las tablas y vuelve a sembrar la Master Password inicial. */
export async function resetDatabase(): Promise<void> {
  const prisma = new PrismaClient();
  try {
    await prisma.$executeRawUnsafe(
      'TRUNCATE users, songs, setlists, setlist_items, calendar_events, comments, ' +
        'comment_reads, announcements, announcement_reads, app_settings, audit_log, sync_deletions CASCADE',
    );
    await seed(prisma);
  } finally {
    await prisma.$disconnect();
  }
}

export interface Session {
  id: string;
  accessToken: string;
  refreshToken: string;
  user?: { status: string; role: string };
}

/**
 * Registra un usuario. Las cuentas nuevas quedan pendientes; por defecto se aprueban
 * directo en la base para que las pruebas usen la API como un miembro del equipo.
 */
export async function register(
  app: INestApplication,
  username: string,
  { password = 'clave-segura-123', approve = true } = {},
): Promise<Session> {
  const res = await request(app.getHttpServer())
    .post('/api/v1/auth/register')
    .send({ username, displayName: username.toUpperCase(), password })
    .expect(201);
  if (approve) {
    const prisma = new PrismaClient();
    try {
      await prisma.user.update({ where: { id: res.body.user.id }, data: { status: 'active' } });
    } finally {
      await prisma.$disconnect();
    }
  }
  return { id: res.body.user.id, ...res.body };
}

export const bearer = (s: { accessToken: string }) => ({
  Authorization: `Bearer ${s.accessToken}`,
});
