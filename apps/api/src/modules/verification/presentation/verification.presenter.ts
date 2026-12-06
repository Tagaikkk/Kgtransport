import { VerificationStatusView } from '../application/verification.service';
import { VerificationDocument } from '../domain/verification';

export const presentDocument = (d: VerificationDocument & { url?: string }) => ({
  id: d.id,
  type: d.type,
  vehicle_id: d.vehicleId,
  status: d.status,
  rejection_reason: d.rejectionReason,
  ...(d.url && { url: d.url }),
  created_at: d.createdAt.toISOString(),
});

export function presentVerification(v: VerificationStatusView) {
  const p = v.driver.profile;
  return {
    driver: {
      status: p.verificationStatus,
      rejection_reason: p.rejectionReason,
      license: { number: p.licenseNumber, categories: p.licenseCategories, expires_at: p.licenseExpiresAt },
      documents: v.driver.documents.map(presentDocument),
      missing: v.driver.missingDocuments,
    },
    vehicles: v.vehicles.map((x) => ({
      id: x.vehicle.id,
      plate_number: x.vehicle.plateNumber,
      category_code: x.vehicle.categoryCode,
      status: x.vehicle.verificationStatus,
      rejection_reason: x.vehicle.rejectionReason,
      documents: x.documents.map(presentDocument),
      missing: [...x.missingDocuments, ...x.missingSpecs, ...(x.photosMissing > 0 ? ['photos'] : [])],
      photos_count: x.photosCount,
    })),
  };
}
