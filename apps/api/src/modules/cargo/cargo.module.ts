import { Module } from '@nestjs/common';
import { BillingModule } from '../billing/billing.module';
import { GarageModule } from '../garage/garage.module';
import { CargoService } from './application/cargo.service';
import { CargoRepository } from './infrastructure/cargo.repository';
import { CargoController } from './presentation/cargo.controller';

@Module({
  imports: [GarageModule, BillingModule],
  controllers: [CargoController],
  providers: [CargoRepository, CargoService],
})
export class CargoModule {}
