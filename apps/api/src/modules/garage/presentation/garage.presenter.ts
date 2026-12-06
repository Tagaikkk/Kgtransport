import { Locale } from '../../../shared/i18n/locale';
import { GarageView } from '../application/garage.service';
import { requiredSpecs, Vehicle, VehicleCategory } from '../domain/vehicle';

export function presentCategory(c: VehicleCategory, locale: Locale) {
  return {
    code: c.code,
    name: locale === 'ky' ? c.nameKy : c.nameRu,
    modules: c.modules,
    icon: c.icon,
    required_specs: requiredSpecs(c),
    spec_schema: c.specSchema,
  };
}

export function presentVehicle(v: Vehicle, view: GarageView, locale: Locale, publicUrl: (key: string) => string) {
  const category = view.categories.get(v.categoryCode);
  return {
    id: v.id,
    category: category ? { code: category.code, name: locale === 'ky' ? category.nameKy : category.nameRu, modules: category.modules } : { code: v.categoryCode },
    make: v.make,
    model: v.model,
    year: v.year,
    color: v.color,
    plate_number: v.plateNumber,
    specs: v.specs,
    extra_specs: v.extraSpecs,
    verification_status: v.verificationStatus,
    rejection_reason: v.rejectionReason,
    is_active: view.activeVehicleId === v.id,
    photos: (view.photos.get(v.id) ?? []).map((p) => ({ id: p.id, url: publicUrl(p.fileKey), kind: p.kind, sort_order: p.sortOrder })),
    created_at: v.createdAt.toISOString(),
  };
}
