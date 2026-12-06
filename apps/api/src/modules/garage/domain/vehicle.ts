import type { ServiceModule, VehiclePhotoKind, VerificationStatus } from '../../../infrastructure/db/schema';

/** Типизированные характеристики (snake_case = имена колонок = ключи spec_schema.required = поля API). */
export const SPEC_FIELDS = ['seats', 'payload_kg', 'cargo_volume_m3', 'lift_capacity_t', 'boom_reach_m', 'bucket_volume_m3'] as const;
export type SpecField = (typeof SPEC_FIELDS)[number];
export type VehicleSpecs = Record<SpecField, number | null>;

export interface VehicleCategory {
  code: string;
  modules: ServiceModule[];
  nameRu: string;
  nameKy: string;
  icon: string | null;
  specSchema: { required?: string[] };
  sortOrder: number;
  isActive: boolean;
}

export interface Vehicle {
  id: string;
  ownerId: string;
  categoryCode: string;
  make: string;
  model: string;
  year: number | null;
  color: string | null;
  plateNumber: string;
  specs: VehicleSpecs;
  extraSpecs: Record<string, unknown>;
  verificationStatus: VerificationStatus;
  rejectionReason: string | null;
  submittedAt: Date | null;
  createdAt: Date;
}

export interface VehiclePhoto {
  id: string;
  vehicleId: string;
  fileKey: string;
  kind: VehiclePhotoKind;
  sortOrder: number;
}

export type NewVehicle = Pick<Vehicle, 'ownerId' | 'categoryCode' | 'make' | 'model' | 'year' | 'color' | 'plateNumber' | 'specs' | 'extraSpecs'>;
export type VehiclePatch = Partial<
  Pick<Vehicle, 'categoryCode' | 'make' | 'model' | 'year' | 'color' | 'plateNumber' | 'specs' | 'extraSpecs' | 'verificationStatus' | 'rejectionReason'>
>;

export const MAX_VEHICLE_PHOTOS = 10;

export function requiredSpecs(category: Pick<VehicleCategory, 'specSchema'>): SpecField[] {
  const req = category.specSchema.required ?? [];
  return SPEC_FIELDS.filter((f) => req.includes(f));
}

export function missingSpecs(category: Pick<VehicleCategory, 'specSchema'>, specs: VehicleSpecs): SpecField[] {
  return requiredSpecs(category).filter((f) => specs[f] === null || specs[f] === undefined);
}

/** Изменение этих полей у одобренной машины требует повторной модерации. */
export function touchesVerifiedData(before: Vehicle, patch: VehiclePatch): boolean {
  const scalar: (keyof Vehicle)[] = ['categoryCode', 'make', 'model', 'year', 'plateNumber'];
  if (scalar.some((k) => k in patch && patch[k as keyof VehiclePatch] !== before[k])) return true;
  if (!patch.specs) return false;
  return SPEC_FIELDS.some((f) => patch.specs![f] !== before.specs[f]);
}

export abstract class VehicleCategoryRepository {
  abstract list(module?: ServiceModule): Promise<VehicleCategory[]>;
  abstract find(code: string): Promise<VehicleCategory | null>;
}

export abstract class VehicleRepository {
  abstract listByOwner(ownerId: string): Promise<Vehicle[]>;
  abstract findOwned(ownerId: string, id: string): Promise<Vehicle | null>;
  /** Для админки: без проверки владельца. */
  abstract findById(id: string): Promise<Vehicle | null>;
  /** Бросает PLATE_ALREADY_REGISTERED, если номер занят активной машиной. */
  abstract create(v: NewVehicle): Promise<Vehicle>;
  abstract update(id: string, patch: VehiclePatch): Promise<Vehicle>;
  /** Архивирует и снимает с «активной», если была выбрана. */
  abstract archive(ownerId: string, id: string): Promise<void>;
  abstract photos(vehicleIds: string[]): Promise<VehiclePhoto[]>;
  abstract addPhoto(p: Omit<VehiclePhoto, 'id' | 'sortOrder'>): Promise<VehiclePhoto>;
  abstract deletePhoto(vehicleId: string, photoId: string): Promise<boolean>;
  abstract activeVehicleId(ownerId: string): Promise<string | null>;
  abstract setActive(ownerId: string, vehicleId: string | null): Promise<void>;
}
