import { Injectable } from '@nestjs/common';
import { UserRole } from '../../../infrastructure/db/schema';
import { isOwnedFileKey, StorageService } from '../../../infrastructure/storage/storage.service';
import { AppError } from '../../../shared/errors/app-error';
import { Locale } from '../../../shared/i18n/locale';
import { DriverProfile, DriverProfileRepository, SessionRepository, User, UserRepository } from '../domain/user';
import { ActiveVehicleSummary, ProfileQuery } from '../infrastructure/profile.query';

export interface Profile {
  user: User;
  avatarUrl: string | null;
  driver: (DriverProfile & { activeVehicle: ActiveVehicleSummary | null }) | null;
}

@Injectable()
export class ProfileService {
  constructor(
    private readonly users: UserRepository,
    private readonly drivers: DriverProfileRepository,
    private readonly sessions: SessionRepository,
    private readonly query: ProfileQuery,
    private readonly storage: StorageService,
  ) {}

  async getProfile(userId: string): Promise<Profile> {
    const user = await this.users.findById(userId);
    if (!user) throw new AppError('UNAUTHORIZED', 401);
    const driver = await this.drivers.find(userId);
    const activeVehicle = driver?.activeVehicleId ? await this.query.activeVehicle(userId, driver.activeVehicleId) : null;
    return {
      user,
      avatarUrl: user.avatarKey ? this.storage.publicUrl(user.avatarKey) : null,
      driver: driver ? { ...driver, activeVehicle } : null,
    };
  }

  async updateProfile(userId: string, patch: { fullName?: string; locale?: Locale; avatarKey?: string | null }): Promise<Profile> {
    if (patch.avatarKey) {
      const ok = isOwnedFileKey(patch.avatarKey, 'avatar', userId) && (await this.storage.exists(patch.avatarKey));
      if (!ok) throw new AppError('INVALID_FILE_KEY', 422);
    }
    const clean = Object.fromEntries(Object.entries(patch).filter(([, v]) => v !== undefined));
    if (Object.keys(clean).length > 0) await this.users.update(userId, clean);
    return this.getProfile(userId);
  }

  /** Переключатель «Заказчик ↔ Водитель». Профиль водителя создаётся при первом переключении. */
  async switchRole(userId: string, role: UserRole): Promise<Profile> {
    if (role === 'driver') await this.drivers.ensure(userId);
    await this.users.update(userId, { activeRole: role });
    return this.getProfile(userId);
  }

  async updateDevice(sessionId: string, patch: { fcmToken?: string; appVersion?: string }): Promise<void> {
    await this.sessions.updateDevice(sessionId, patch);
  }
}
