/**
 * Semilla idempotente: se ejecuta en cada arranque (ver render.yaml).
 * Solo crea la Master Password inicial si todavía no existe; nunca la sobrescribe.
 *
 * Recuperación: con `RESET_MASTER_PASSWORD=true` vuelve a poner la inicial ("Master Password")
 * y exige cambiarla en el próximo uso. Quitar la variable después del reinicio.
 */
import { PrismaClient } from '@prisma/client';
import * as argon2 from 'argon2';

const INITIAL_MASTER_PASSWORD = 'Master Password';

export async function seed(
  prisma: PrismaClient,
  reset = process.env.RESET_MASTER_PASSWORD === 'true',
): Promise<void> {
  const existing = await prisma.appSetting.findUnique({ where: { key: 'master_password_hash' } });
  if (existing && !reset) {
    console.log('[seed] Master Password ya configurada; nada que hacer.');
    return;
  }
  const hash = await argon2.hash(INITIAL_MASTER_PASSWORD, { type: argon2.argon2id });
  await prisma.$transaction([
    prisma.appSetting.upsert({
      where: { key: 'master_password_hash' },
      create: { key: 'master_password_hash', value: hash },
      update: { value: hash },
    }),
    prisma.appSetting.upsert({
      where: { key: 'master_password_must_change' },
      create: { key: 'master_password_must_change', value: 'true' },
      update: { value: 'true' },
    }),
  ]);
  if (existing) {
    console.warn(
      '[seed] RESET_MASTER_PASSWORD: Master Password restablecida a la inicial. ' +
        'Quita la variable de entorno.',
    );
  } else {
    console.log('[seed] Master Password inicial sembrada (debe cambiarse en el primer uso).');
  }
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
