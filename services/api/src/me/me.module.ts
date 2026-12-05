import { Module } from '@nestjs/common';
import { AdminModule } from '../admin/admin.module';
import { MeController } from './me.controller';
import { MeService } from './me.service';

@Module({
  imports: [AdminModule],
  controllers: [MeController],
  providers: [MeService],
})
export class MeModule {}
