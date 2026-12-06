import { Module } from '@nestjs/common';
import { BillingModule } from '../billing/billing.module';
import { GarageModule } from '../garage/garage.module';
import { GeoModule } from '../geo/geo.module';
import { IntercityService } from './application/intercity.service';
import { IntercityRepository } from './infrastructure/intercity.repository';
import { IntercityController } from './presentation/intercity.controller';

@Module({
  imports: [GarageModule, BillingModule, GeoModule],
  controllers: [IntercityController],
  providers: [IntercityRepository, IntercityService],
})
export class IntercityModule {}
