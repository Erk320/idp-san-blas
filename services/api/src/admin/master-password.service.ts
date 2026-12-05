import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { hashPassword, verifyPassword } from '../auth/passwords';
import { Errors } from '../common/app-error';
import { PrismaService } from '../prisma/prisma.service';

export const MASTER_HASH_KEY = 'master_password_hash';
export const MASTER_MUST_CHANGE_KEY = 'master_password_must_change';
export const INITIAL_MASTER_PASSWORD = 'Master Password';

@Injectable()
export class MasterPasswordService {
  constructor(private readonly prisma: PrismaService) {}

  async verify(plain: string): Promise<boolean> {
    const setting = await this.prisma.appSetting.findUnique({ where: { key: MASTER_HASH_KEY } });
    if (!setting) throw Errors.masterPasswordNoConfigurada();
    return verifyPassword(setting.value, plain);
  }

  async mustChange(): Promise<boolean> {
    const setting = await this.prisma.appSetting.findUnique({
      where: { key: MASTER_MUST_CHANGE_KEY },
    });
    return setting?.value === 'true';
  }

  async change(plain: string, tx: Prisma.TransactionClient = this.prisma): Promise<void> {
    if (plain === INITIAL_MASTER_PASSWORD) throw Errors.masterPasswordInvalida();
    const hash = await hashPassword(plain);
    await tx.appSetting.upsert({
      where: { key: MASTER_HASH_KEY },
      create: { key: MASTER_HASH_KEY, value: hash },
      update: { value: hash },
    });
    await tx.appSetting.upsert({
      where: { key: MASTER_MUST_CHANGE_KEY },
      create: { key: MASTER_MUST_CHANGE_KEY, value: 'false' },
      update: { value: 'false' },
    });
  }
}
