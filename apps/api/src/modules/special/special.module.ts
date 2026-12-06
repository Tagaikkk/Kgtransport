import { Module } from '@nestjs/common';
import { BillingModule } from '../billing/billing.module';
import { GarageModule } from '../garage/garage.module';
import { SpecialService } from './application/special.service';
import { SpecialRepository } from './infrastructure/special.repository';
import { SpecialController } from './presentation/special.controller';

@Module({
  imports: [GarageModule, BillingModule],
  controllers: [SpecialController],
  providers: [SpecialRepository, SpecialService],
})
export class SpecialModule {}
