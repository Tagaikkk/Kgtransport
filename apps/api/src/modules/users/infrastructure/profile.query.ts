import { Inject, Injectable } from '@nestjs/common';
import { and, eq } from 'drizzle-orm';
import { DB, Db } from '../../../infrastructure/db/db.module';
import { vehicleCategories, vehicles } from '../../../infrastructure/db/schema';

export interface ActiveVehicleSummary {
  id: string;
  categoryCode: string;
  categoryNameRu: string;
  categoryNameKy: string;
  make: string;
  model: string;
  plateNumber: string;
  verificationStatus: string;
}

/** Read-model для /me: краткие данные активной машины. */
@Injectable()
export class ProfileQuery {
  constructor(@Inject(DB) private readonly db: Db) {}

  async activeVehicle(ownerId: string, vehicleId: string): Promise<ActiveVehicleSummary | null> {
    const [row] = await this.db
      .select({
        id: vehicles.id,
        categoryCode: vehicles.categoryCode,
        categoryNameRu: vehicleCategories.nameRu,
        categoryNameKy: vehicleCategories.nameKy,
        make: vehicles.make,
        model: vehicles.model,
        plateNumber: vehicles.plateNumber,
        verificationStatus: vehicles.verificationStatus,
      })
      .from(vehicles)
      .innerJoin(vehicleCategories, eq(vehicleCategories.code, vehicles.categoryCode))
      .where(and(eq(vehicles.id, vehicleId), eq(vehicles.ownerId, ownerId)));
    return row ?? null;
  }
}
