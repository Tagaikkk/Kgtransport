import type { UserRole, VerificationStatus } from '../../../infrastructure/db/schema';
import type { Locale } from '../../../shared/i18n/locale';

export interface User {
  id: string;
  phone: string;
  fullName: string | null;
  avatarKey: string | null;
  locale: Locale;
  activeRole: UserRole;
  clientRating: number | null;
  clientRatingCount: number;
  isBlocked: boolean;
  createdAt: Date;
}

export interface DriverProfile {
  userId: string;
  verificationStatus: VerificationStatus;
  rejectionReason: string | null;
  licenseNumber: string | null;
  licenseCategories: string | null;
  licenseExpiresAt: string | null;
  activeVehicleId: string | null;
  rating: number | null;
  ratingCount: number;
  completedCount: number;
  submittedAt: Date | null;
  verifiedAt: Date | null;
}

export type DevicePlatform = 'android' | 'ios';

export abstract class UserRepository {
  abstract findById(id: string): Promise<User | null>;
  abstract findOrCreateByPhone(phone: string, locale: Locale): Promise<{ user: User; isNew: boolean }>;
  abstract update(id: string, patch: Partial<Pick<User, 'fullName' | 'avatarKey' | 'locale' | 'activeRole'>>): Promise<User>;
}

export abstract class DriverProfileRepository {
  abstract find(userId: string): Promise<DriverProfile | null>;
  /** Создаёт профиль водителя при первом переключении в роль (идемпотентно). */
  abstract ensure(userId: string): Promise<DriverProfile>;
}

export abstract class SessionRepository {
  /** Вход с устройства: одна сессия на (user, device); повторный вход заменяет её (новый id → старый refresh мёртв). */
  abstract upsert(params: {
    id: string;
    userId: string;
    deviceId: string;
    platform: DevicePlatform;
    appVersion?: string;
    fcmToken?: string;
    refreshHash: string;
    expiresAt: Date;
  }): Promise<void>;
  /** Атомарная ротация refresh-токена (compare-and-swap по хэшу). null — токен невалиден/использован. */
  abstract rotate(sessionId: string, oldHash: string, newHash: string, expiresAt: Date): Promise<{ userId: string } | null>;
  abstract revoke(sessionId: string): Promise<void>;
  abstract revokeAllForUser(userId: string): Promise<void>;
  abstract updateDevice(sessionId: string, patch: { fcmToken?: string; appVersion?: string }): Promise<void>;
}
