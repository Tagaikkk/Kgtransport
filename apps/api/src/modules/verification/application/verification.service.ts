import { Injectable } from '@nestjs/common';
import { DocumentType } from '../../../infrastructure/db/schema';
import { isOwnedFileKey, StorageService } from '../../../infrastructure/storage/storage.service';
import { AppError } from '../../../shared/errors/app-error';
import { missingSpecs, SpecField, Vehicle, VehicleCategoryRepository, VehicleRepository } from '../../garage/domain/vehicle';
import { DriverProfile, DriverProfileRepository } from '../../users/domain/user';
import {
  DRIVER_REQUIRED_DOCS, isEditable, isVehicleDocType, MIN_VEHICLE_PHOTOS, missingDocuments, VEHICLE_REQUIRED_DOCS, VerificationDocument,
  VerificationRepository,
} from '../domain/verification';

export interface VehicleVerification {
  vehicle: Vehicle;
  documents: VerificationDocument[];
  missingDocuments: DocumentType[];
  missingSpecs: SpecField[];
  photosCount: number;
  photosMissing: number;
}

export interface VerificationStatusView {
  driver: { profile: DriverProfile; documents: VerificationDocument[]; missingDocuments: DocumentType[] };
  vehicles: VehicleVerification[];
}

export interface SubmitInput {
  licenseNumber?: string;
  licenseCategories?: string;
  licenseExpiresAt?: string;
  vehicleIds?: string[];
}

@Injectable()
export class VerificationService {
  constructor(
    private readonly repo: VerificationRepository,
    private readonly drivers: DriverProfileRepository,
    private readonly vehicles: VehicleRepository,
    private readonly categories: VehicleCategoryRepository,
    private readonly storage: StorageService,
  ) {}

  private async requireDriver(userId: string): Promise<DriverProfile> {
    const profile = await this.drivers.find(userId);
    if (!profile) throw new AppError('DRIVER_ROLE_REQUIRED', 403);
    return profile;
  }

  async status(userId: string): Promise<VerificationStatusView> {
    const profile = await this.requireDriver(userId);
    const [docs, list, categories] = await Promise.all([this.repo.documents(userId), this.vehicles.listByOwner(userId), this.categories.list()]);
    const photos = await this.vehicles.photos(list.map((v) => v.id));
    const catByCode = new Map(categories.map((c) => [c.code, c]));

    const driverDocs = docs.filter((d) => d.vehicleId === null);
    return {
      driver: { profile, documents: driverDocs, missingDocuments: missingDocuments(DRIVER_REQUIRED_DOCS, driverDocs) },
      vehicles: list.map((vehicle) => {
        const vDocs = docs.filter((d) => d.vehicleId === vehicle.id);
        const photosCount = photos.filter((p) => p.vehicleId === vehicle.id).length;
        const category = catByCode.get(vehicle.categoryCode);
        return {
          vehicle,
          documents: vDocs,
          missingDocuments: missingDocuments(VEHICLE_REQUIRED_DOCS, vDocs),
          missingSpecs: category ? missingSpecs(category, vehicle.specs) : [],
          photosCount,
          photosMissing: Math.max(0, MIN_VEHICLE_PHOTOS - photosCount),
        };
      }),
    };
  }

  async addDocument(userId: string, input: { type: DocumentType; fileKey: string; vehicleId?: string }): Promise<VerificationDocument> {
    const profile = await this.requireDriver(userId);
    if (isVehicleDocType(input.type) !== !!input.vehicleId) throw new AppError('DOCUMENT_TARGET_MISMATCH', 422);

    if (input.vehicleId) {
      const vehicle = await this.vehicles.findOwned(userId, input.vehicleId);
      if (!vehicle) throw new AppError('VEHICLE_NOT_FOUND', 404);
      if (!isEditable(vehicle.verificationStatus)) throw new AppError('VERIFICATION_LOCKED', 409);
    } else if (!isEditable(profile.verificationStatus)) {
      throw new AppError('VERIFICATION_LOCKED', 409);
    }

    if (!isOwnedFileKey(input.fileKey, 'document', userId) || !(await this.storage.exists(input.fileKey))) {
      throw new AppError('INVALID_FILE_KEY', 422);
    }
    return this.repo.addDocument({ userId, vehicleId: input.vehicleId ?? null, type: input.type, fileKey: input.fileKey });
  }

  /**
   * Отправка на модерацию: водитель (если ещё не проверен) + машины (явно указанные или все черновики).
   * Всё или ничего: при нехватке данных — 422 со списком, что дозагрузить.
   */
  async submit(userId: string, input: SubmitInput): Promise<void> {
    const view = await this.status(userId);
    const { profile } = view.driver;
    const missing: { driver?: string[]; vehicles?: Record<string, string[]> } = {};

    let driver: { licenseNumber: string; licenseCategories: string | null; licenseExpiresAt: string } | undefined;
    if (isEditable(profile.verificationStatus)) {
      const driverMissing: string[] = [...view.driver.missingDocuments];
      const licenseNumber = input.licenseNumber ?? profile.licenseNumber;
      const licenseExpiresAt = input.licenseExpiresAt ?? profile.licenseExpiresAt;
      if (!licenseNumber) driverMissing.push('license_number');
      if (!licenseExpiresAt) driverMissing.push('license_expires_at');
      else if (licenseExpiresAt <= new Date().toISOString().slice(0, 10)) throw new AppError('LICENSE_EXPIRED', 422);
      if (driverMissing.length) missing.driver = driverMissing;
      else driver = { licenseNumber: licenseNumber!, licenseExpiresAt: licenseExpiresAt!, licenseCategories: input.licenseCategories ?? profile.licenseCategories };
    }

    const explicit = input.vehicleIds !== undefined;
    const targets = explicit
      ? input.vehicleIds!.map((id) => {
          const v = view.vehicles.find((x) => x.vehicle.id === id);
          if (!v) throw new AppError('VEHICLE_NOT_FOUND', 404);
          if (!isEditable(v.vehicle.verificationStatus)) throw new AppError('VERIFICATION_LOCKED', 409);
          return v;
        })
      : view.vehicles.filter((v) => isEditable(v.vehicle.verificationStatus));

    for (const v of targets) {
      const m = [...v.missingDocuments, ...v.missingSpecs, ...(v.photosMissing > 0 ? ['photos'] : [])];
      if (m.length) (missing.vehicles ??= {})[v.vehicle.id] = m;
    }

    if (missing.driver || missing.vehicles) throw new AppError('VERIFICATION_INCOMPLETE', 422, { details: { missing } });
    if (!driver && targets.length === 0) throw new AppError('NOTHING_TO_SUBMIT', 409);

    await this.repo.submit({ userId, driver, vehicleIds: targets.map((v) => v.vehicle.id) });
  }
}
