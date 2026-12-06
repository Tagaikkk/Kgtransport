import { Locale } from '../../../shared/i18n/locale';
import { Profile } from '../application/profile.service';

/** Контракт ответа /me (snake_case, суммы — тыйыны, даты — ISO 8601 UTC). */
export function presentProfile(p: Profile, locale: Locale) {
  const { user, driver } = p;
  return {
    id: user.id,
    phone: user.phone,
    full_name: user.fullName,
    avatar_url: p.avatarUrl,
    locale: user.locale,
    active_role: user.activeRole,
    client_rating: user.clientRating === null ? null : { value: user.clientRating, count: user.clientRatingCount },
    driver: driver && {
      verification_status: driver.verificationStatus,
      rejection_reason: driver.rejectionReason,
      license_expires_at: driver.licenseExpiresAt,
      rating: driver.rating === null ? null : { value: driver.rating, count: driver.ratingCount },
      completed_count: driver.completedCount,
      active_vehicle: driver.activeVehicle && {
        id: driver.activeVehicle.id,
        category_code: driver.activeVehicle.categoryCode,
        category_name: locale === 'ky' ? driver.activeVehicle.categoryNameKy : driver.activeVehicle.categoryNameRu,
        make: driver.activeVehicle.make,
        model: driver.activeVehicle.model,
        plate_number: driver.activeVehicle.plateNumber,
        verification_status: driver.activeVehicle.verificationStatus,
      },
    },
    created_at: user.createdAt.toISOString(),
  };
}
