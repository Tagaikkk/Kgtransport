import { Module } from '@nestjs/common';
import { UsersModule } from '../users/users.module';
import { DriverEligibility } from './application/driver-eligibility.service';
import { GarageService } from './application/garage.service';
import { VehicleCategoryRepository, VehicleRepository } from './domain/vehicle';
import { DrizzleVehicleCategoryRepository, DrizzleVehicleRepository } from './infrastructure/drizzle-garage.repository';
import { CategoriesController, GarageController } from './presentation/garage.controller';

@Module({
  imports: [UsersModule],
  controllers: [CategoriesController, GarageController],
  providers: [
    GarageService,
    DriverEligibility,
    { provide: VehicleRepository, useClass: DrizzleVehicleRepository },
    { provide: VehicleCategoryRepository, useClass: DrizzleVehicleCategoryRepository },
  ],
  exports: [VehicleRepository, VehicleCategoryRepository, DriverEligibility],
})
export class GarageModule {}
