import { Inject, Injectable } from '@nestjs/common';
import { and, arrayContains, asc, count, eq, inArray } from 'drizzle-orm';
import { DB, Db } from '../../../infrastructure/db/db.module';
import { driverProfiles, ServiceModule, vehicleCategories, vehiclePhotos, vehicles } from '../../../infrastructure/db/schema';
import { isUniqueViolation } from '../../../shared/db-errors';
import { AppError } from '../../../shared/errors/app-error';
import {
  MAX_VEHICLE_PHOTOS, NewVehicle, Vehicle, VehicleCategory, VehicleCategoryRepository, VehiclePatch, VehiclePhoto, VehicleRepository, VehicleSpecs,
} from '../domain/vehicle';

type VehicleRow = typeof vehicles.$inferSelect;

const toVehicle = (r: VehicleRow): Vehicle => ({
  id: r.id,
  ownerId: r.ownerId,
  categoryCode: r.categoryCode,
  make: r.make,
  model: r.model,
  year: r.year,
  color: r.color,
  plateNumber: r.plateNumber,
  specs: {
    seats: r.seats,
    payload_kg: r.payloadKg,
    cargo_volume_m3: r.cargoVolumeM3,
    lift_capacity_t: r.liftCapacityT,
    boom_reach_m: r.boomReachM,
    bucket_volume_m3: r.bucketVolumeM3,
  },
  extraSpecs: r.specs,
  verificationStatus: r.verificationStatus,
  rejectionReason: r.rejectionReason,
  submittedAt: r.submittedAt,
  createdAt: r.createdAt,
});

const specColumns = (s: VehicleSpecs) => ({
  seats: s.seats,
  payloadKg: s.payload_kg,
  cargoVolumeM3: s.cargo_volume_m3,
  liftCapacityT: s.lift_capacity_t,
  boomReachM: s.boom_reach_m,
  bucketVolumeM3: s.bucket_volume_m3,
});

const PLATE_INDEX = 'ux_vehicles_plate_active';

@Injectable()
export class DrizzleVehicleCategoryRepository extends VehicleCategoryRepository {
  constructor(@Inject(DB) private readonly db: Db) {
    super();
  }

  async list(module?: ServiceModule): Promise<VehicleCategory[]> {
    const where = module
      ? and(eq(vehicleCategories.isActive, true), arrayContains(vehicleCategories.modules, [module]))
      : eq(vehicleCategories.isActive, true);
    return this.db.select().from(vehicleCategories).where(where).orderBy(asc(vehicleCategories.sortOrder));
  }

  async find(code: string): Promise<VehicleCategory | null> {
    const [row] = await this.db.select().from(vehicleCategories).where(eq(vehicleCategories.code, code));
    return row ?? null;
  }
}

@Injectable()
export class DrizzleVehicleRepository extends VehicleRepository {
  constructor(@Inject(DB) private readonly db: Db) {
    super();
  }

  async listByOwner(ownerId: string): Promise<Vehicle[]> {
    const rows = await this.db
      .select()
      .from(vehicles)
      .where(and(eq(vehicles.ownerId, ownerId), eq(vehicles.isArchived, false)))
      .orderBy(asc(vehicles.createdAt));
    return rows.map(toVehicle);
  }

  async findOwned(ownerId: string, id: string): Promise<Vehicle | null> {
    const [row] = await this.db
      .select()
      .from(vehicles)
      .where(and(eq(vehicles.id, id), eq(vehicles.ownerId, ownerId), eq(vehicles.isArchived, false)));
    return row ? toVehicle(row) : null;
  }

  async findById(id: string): Promise<Vehicle | null> {
    const [row] = await this.db.select().from(vehicles).where(eq(vehicles.id, id));
    return row ? toVehicle(row) : null;
  }

  async create(v: NewVehicle): Promise<Vehicle> {
    try {
      const [row] = await this.db
        .insert(vehicles)
        .values({
          ownerId: v.ownerId,
          categoryCode: v.categoryCode,
          make: v.make,
          model: v.model,
          year: v.year,
          color: v.color,
          plateNumber: v.plateNumber,
          specs: v.extraSpecs,
          ...specColumns(v.specs),
        })
        .returning();
      return toVehicle(row);
    } catch (e) {
      if (isUniqueViolation(e, PLATE_INDEX)) throw new AppError('PLATE_ALREADY_REGISTERED', 409);
      throw e;
    }
  }

  async update(id: string, patch: VehiclePatch): Promise<Vehicle> {
    const { specs, extraSpecs, ...rest } = patch;
    try {
      const [row] = await this.db
        .update(vehicles)
        .set({ ...rest, ...(specs && specColumns(specs)), ...(extraSpecs && { specs: extraSpecs }) })
        .where(eq(vehicles.id, id))
        .returning();
      return toVehicle(row);
    } catch (e) {
      if (isUniqueViolation(e, PLATE_INDEX)) throw new AppError('PLATE_ALREADY_REGISTERED', 409);
      throw e;
    }
  }

  async archive(ownerId: string, id: string): Promise<void> {
    await this.db.transaction(async (tx) => {
      await tx
        .update(driverProfiles)
        .set({ activeVehicleId: null })
        .where(and(eq(driverProfiles.userId, ownerId), eq(driverProfiles.activeVehicleId, id)));
      await tx.update(vehicles).set({ isArchived: true }).where(and(eq(vehicles.id, id), eq(vehicles.ownerId, ownerId)));
    });
  }

  async photos(vehicleIds: string[]): Promise<VehiclePhoto[]> {
    if (vehicleIds.length === 0) return [];
    return this.db
      .select({
        id: vehiclePhotos.id,
        vehicleId: vehiclePhotos.vehicleId,
        fileKey: vehiclePhotos.fileKey,
        kind: vehiclePhotos.kind,
        sortOrder: vehiclePhotos.sortOrder,
      })
      .from(vehiclePhotos)
      .where(inArray(vehiclePhotos.vehicleId, vehicleIds))
      .orderBy(asc(vehiclePhotos.sortOrder), asc(vehiclePhotos.createdAt));
  }

  /** Лимит фото проверяется под блокировкой строки машины — параллельные загрузки не превысят его. */
  async addPhoto(p: Omit<VehiclePhoto, 'id' | 'sortOrder'>): Promise<VehiclePhoto> {
    return this.db.transaction(async (tx) => {
      await tx.select({ id: vehicles.id }).from(vehicles).where(eq(vehicles.id, p.vehicleId)).for('update');
      const [{ n }] = await tx.select({ n: count() }).from(vehiclePhotos).where(eq(vehiclePhotos.vehicleId, p.vehicleId));
      if (n >= MAX_VEHICLE_PHOTOS) throw new AppError('PHOTO_LIMIT_REACHED', 409, { params: { max: MAX_VEHICLE_PHOTOS } });
      const [row] = await tx
        .insert(vehiclePhotos)
        .values({ ...p, sortOrder: n })
        .returning({
          id: vehiclePhotos.id,
          vehicleId: vehiclePhotos.vehicleId,
          fileKey: vehiclePhotos.fileKey,
          kind: vehiclePhotos.kind,
          sortOrder: vehiclePhotos.sortOrder,
        });
      return row;
    });
  }

  async deletePhoto(vehicleId: string, photoId: string): Promise<boolean> {
    const rows = await this.db
      .delete(vehiclePhotos)
      .where(and(eq(vehiclePhotos.id, photoId), eq(vehiclePhotos.vehicleId, vehicleId)))
      .returning({ id: vehiclePhotos.id });
    return rows.length > 0;
  }

  async activeVehicleId(ownerId: string): Promise<string | null> {
    const [row] = await this.db
      .select({ id: driverProfiles.activeVehicleId })
      .from(driverProfiles)
      .where(eq(driverProfiles.userId, ownerId));
    return row?.id ?? null;
  }

  async setActive(ownerId: string, vehicleId: string | null): Promise<void> {
    await this.db.update(driverProfiles).set({ activeVehicleId: vehicleId }).where(eq(driverProfiles.userId, ownerId));
  }
}

