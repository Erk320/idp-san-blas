import { Module } from '@nestjs/common';
import { AdminController } from './admin.controller';
import { MasterPasswordService } from './master-password.service';

@Module({
  controllers: [AdminController],
  providers: [MasterPasswordService],
  exports: [MasterPasswordService],
})
export class AdminModule {}
