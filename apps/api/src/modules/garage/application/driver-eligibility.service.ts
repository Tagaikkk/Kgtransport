import { Inject, Injectable } from '@nestjs/common';
import { sql } from 'drizzle-orm';
import { DB, Db, DbOrTx } from '../../../infrastructure/db/db.module';
import type { ServiceModule } from '../../../infrastructure/db/schema';
import { AppError } from '../../../shared/errors/app-error';

export interface EligibleVehicle {
  id: string;
  categoryCode: string;
  seats: number | null;
  payloadKg: number | null;
}

/** Работать в разделе может только одобренный водитель на своей одобренной машине подходящей категории. */
@Injectable()
export class DriverEligibility {
  constructor(@Inject(DB) private readonly db: Db) {}

  async require(driverId: string, vehicleId: string, module: ServiceModule, tx: DbOrTx = this.db): Promise<EligibleVehicle> {
    const res = await tx.execute<{
      id: string; category_code: string; seats: number | null; payload_kg: number | null;
      vehicle_status: string; driver_status: string | null; modules: string;
    }>(sql`
      SELECT v.id, v.category_code, v.seats, v.payload_kg, v.verification_status AS vehicle_status,
             d.verification_status AS driver_status, c.modules::text AS modules
        FROM vehicles v
        JOIN vehicle_categories c ON c.code = v.category_code
        LEFT JOIN driver_profiles d ON d.user_id = v.owner_id
       WHERE v.id = ${vehicleId} AND v.owner_id = ${driverId} AND NOT v.is_archived`);
    const v = res.rows[0];
    if (!v) throw new AppError('VEHICLE_NOT_FOUND', 404);
    if (v.driver_status !== 'approved') throw new AppError('DRIVER_NOT_VERIFIED', 403);
    if (v.vehicle_status !== 'approved') throw new AppError('VEHICLE_NOT_APPROVED', 403);
    // modules приходит как '{cargo,special}'
    if (!v.modules.replace(/[{}]/g, '').split(',').includes(module)) throw new AppError('VEHICLE_NOT_SUITABLE', 422);
    return { id: v.id, categoryCode: v.category_code, seats: v.seats, payloadKg: v.payload_kg };
  }
}
