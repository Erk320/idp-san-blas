/**
 * Semilla idempotente: se ejecuta en cada arranque (ver render.yaml).
 * Solo crea la Master Password inicial si todavía no existe; nunca la sobrescribe.
 */
import { PrismaClient } from '@prisma/client';
import * as argon2 from 'argon2';

const INITIAL_MASTER_PASSWORD = 'Master Password';

export async function seed(prisma: PrismaClient): Promise<void> {
  const existing = await prisma.appSetting.findUnique({ where: { key: 'master_password_hash' } });
  if (existing) {
    console.log('[seed] Master Password ya configurada; nada que hacer.');
    return;
  }
  const hash = await argon2.hash(INITIAL_MASTER_PASSWORD, { type: argon2.argon2id });
  await prisma.$transaction([
    prisma.appSetting.create({ data: { key: 'master_password_hash', value: hash } }),
    prisma.appSetting.upsert({
      where: { key: 'master_password_must_change' },
      create: { key: 'master_password_must_change', value: 'true' },
      update: { value: 'true' },
    }),
  ]);
  console.log('[seed] Master Password inicial sembrada (debe cambiarse en el primer uso).');
}

if (require.main === module) {
  const prisma = new PrismaClient();
  seed(prisma)
    .catch((err) => {
      console.error('[seed] Error:', err);
      process.exitCode = 1;
    })
    .finally(() => prisma.$disconnect());
}
