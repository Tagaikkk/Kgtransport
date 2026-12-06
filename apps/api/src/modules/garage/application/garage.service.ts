import { Injectable } from '@nestjs/common';
import { ServiceModule, VehiclePhotoKind } from '../../../infrastructure/db/schema';
import { isOwnedFileKey, StorageService } from '../../../infrastructure/storage/storage.service';
import { AppError } from '../../../shared/errors/app-error';
import { DriverProfileRepository } from '../../users/domain/user';
import { normalizePlate } from '../domain/plate-number';
import {
  missingSpecs, SPEC_FIELDS, touchesVerifiedData, Vehicle, VehicleCategory, VehicleCategoryRepository, VehiclePatch, VehiclePhoto,
  VehicleRepository, VehicleSpecs,
} from '../domain/vehicle';

export interface VehicleInput {
  categoryCode: string;
  make: string;
  model: string;
  year?: number | null;
  color?: string | null;
  plateNumber: string;
  specs: Partial<VehicleSpecs>;
  extraSpecs?: Record<string, unknown>;
}

export interface GarageView {
  vehicles: Vehicle[];
  photos: Map<string, VehiclePhoto[]>;
  categories: Map<string, VehicleCategory>;
  activeVehicleId: string | null;
}

const emptySpecs = (): VehicleSpecs => Object.fromEntries(SPEC_FIELDS.map((f) => [f, null])) as VehicleSpecs;

@Injectable()
export class GarageService {
  constructor(
    private readonly vehicles: VehicleRepository,
    private readonly categories: VehicleCategoryRepository,
    private readonly drivers: DriverProfileRepository,
    private readonly storage: StorageService,
  ) {}

  listCategories(module?: ServiceModule): Promise<VehicleCategory[]> {
    return this.categories.list(module);
  }

  async garage(ownerId: string): Promise<GarageView> {
    const list = await this.vehicles.listByOwner(ownerId);
    return this.view(ownerId, list);
  }

  async vehicleView(ownerId: string, vehicleId: string): Promise<GarageView> {
    return this.view(ownerId, [await this.getOwned(ownerId, vehicleId)]);
  }

  private async view(ownerId: string, list: Vehicle[]): Promise<GarageView> {
    const [photos, categories, activeVehicleId] = await Promise.all([
      this.vehicles.photos(list.map((v) => v.id)),
      this.categories.list(),
      this.vehicles.activeVehicleId(ownerId),
    ]);
    const byVehicle = new Map<string, VehiclePhoto[]>();
    for (const p of photos) byVehicle.set(p.vehicleId, [...(byVehicle.get(p.vehicleId) ?? []), p]);
    return { vehicles: list, photos: byVehicle, categories: new Map(categories.map((c) => [c.code, c])), activeVehicleId };
  }

  private async requireDriver(ownerId: string): Promise<void> {
    if (!(await this.drivers.find(ownerId))) throw new AppError('DRIVER_ROLE_REQUIRED', 403);
  }

  private async getOwned(ownerId: string, id: string): Promise<Vehicle> {
    const v = await this.vehicles.findOwned(ownerId, id);
    if (!v) throw new AppError('VEHICLE_NOT_FOUND', 404);
    return v;
  }

  private async validate(categoryCode: string, plateRaw: string, specs: VehicleSpecs): Promise<string> {
    const category = await this.categories.find(categoryCode);
    if (!category || !category.isActive) throw new AppError('CATEGORY_NOT_FOUND', 422);
    const plate = normalizePlate(plateRaw);
    if (!plate) throw new AppError('INVALID_PLATE', 422);
    const missing = missingSpecs(category, specs);
    if (missing.length > 0) {
      throw new AppError('VEHICLE_SPEC_REQUIRED', 422, { params: { fields: missing.join(', ') }, details: { fields: missing } });
    }
    return plate;
  }

  async create(ownerId: string, input: VehicleInput): Promise<Vehicle> {
    await this.requireDriver(ownerId);
    const specs = { ...emptySpecs(), ...input.specs };
    const plateNumber = await this.validate(input.categoryCode, input.plateNumber, specs);
    const vehicle = await this.vehicles.create({
      ownerId,
      categoryCode: input.categoryCode,
      make: input.make,
      model: input.model,
      year: input.year ?? null,
      color: input.color ?? null,
      plateNumber,
      specs,
      extraSpecs: input.extraSpecs ?? {},
    });
    // первая машина в гараже сразу становится активной
    if (!(await this.vehicles.activeVehicleId(ownerId))) await this.vehicles.setActive(ownerId, vehicle.id);
    return vehicle;
  }

  async update(ownerId: string, id: string, input: Partial<VehicleInput>): Promise<Vehicle> {
    const current = await this.getOwned(ownerId, id);
    const specs = { ...current.specs, ...input.specs };
    const plateNumber = await this.validate(input.categoryCode ?? current.categoryCode, input.plateNumber ?? current.plateNumber, specs);

    const patch: VehiclePatch = {
      ...(input.categoryCode !== undefined && { categoryCode: input.categoryCode }),
      ...(input.make !== undefined && { make: input.make }),
      ...(input.model !== undefined && { model: input.model }),
      ...(input.year !== undefined && { year: input.year }),
      ...(input.color !== undefined && { color: input.color }),
      ...(input.plateNumber !== undefined && { plateNumber }),
      ...(input.specs !== undefined && { specs }),
      ...(input.extraSpecs !== undefined && { extraSpecs: input.extraSpecs }),
    };
    if (touchesVerifiedData(current, patch)) {
      if (current.verificationStatus === 'pending') throw new AppError('VEHICLE_UNDER_REVIEW', 409);
      // одобренная машина с изменёнными ТТХ/номером снова проходит модерацию
      if (current.verificationStatus === 'approved') Object.assign(patch, { verificationStatus: 'draft', rejectionReason: null });
    }
    return Object.keys(patch).length ? this.vehicles.update(id, patch) : current;
  }

  async archive(ownerId: string, id: string): Promise<void> {
    await this.getOwned(ownerId, id);
    await this.vehicles.archive(ownerId, id);
  }

  async addPhoto(ownerId: string, vehicleId: string, fileKey: string, kind: VehiclePhotoKind): Promise<VehiclePhoto> {
    await this.getOwned(ownerId, vehicleId);
    if (!isOwnedFileKey(fileKey, 'vehicle_photo', ownerId) || !(await this.storage.exists(fileKey))) {
      throw new AppError('INVALID_FILE_KEY', 422);
    }
    return this.vehicles.addPhoto({ vehicleId, fileKey, kind });
  }

  async deletePhoto(ownerId: string, vehicleId: string, photoId: string): Promise<void> {
    const v = await this.getOwned(ownerId, vehicleId);
    if (v.verificationStatus === 'pending') throw new AppError('VEHICLE_UNDER_REVIEW', 409);
    if (v.verificationStatus === 'approved' && (await this.vehicles.photos([vehicleId])).length <= 1) {
      throw new AppError('INVALID_STATE', 409);
    }
    if (!(await this.vehicles.deletePhoto(vehicleId, photoId))) throw new AppError('PHOTO_NOT_FOUND', 404);
  }

  async setActive(ownerId: string, vehicleId: string): Promise<void> {
    await this.requireDriver(ownerId);
    await this.getOwned(ownerId, vehicleId);
    await this.vehicles.setActive(ownerId, vehicleId);
  }

  publicUrl(fileKey: string): string {
    return this.storage.publicUrl(fileKey);
  }
}
