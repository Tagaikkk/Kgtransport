import { Inject, Injectable } from '@nestjs/common';
import { and, eq, gt, isNull } from 'drizzle-orm';
import { DB, Db } from '../../../infrastructure/db/db.module';
import { driverProfiles, userDevices, users } from '../../../infrastructure/db/schema';
import { Locale } from '../../../shared/i18n/locale';
import { DriverProfile, DriverProfileRepository, SessionRepository, User, UserRepository } from '../domain/user';

type UserRow = typeof users.$inferSelect;
const toUser = (r: UserRow): User => ({
  id: r.id,
  phone: r.phone,
  fullName: r.fullName,
  avatarKey: r.avatarKey,
  locale: r.locale,
  activeRole: r.activeRole,
  clientRating: r.clientRating,
  clientRatingCount: r.clientRatingCount,
  isBlocked: r.isBlocked,
  createdAt: r.createdAt,
});

@Injectable()
export class DrizzleUserRepository extends UserRepository {
  constructor(@Inject(DB) private readonly db: Db) {
    super();
  }

  async findById(id: string): Promise<User | null> {
    const [row] = await this.db.select().from(users).where(and(eq(users.id, id), isNull(users.deletedAt)));
    return row ? toUser(row) : null;
  }

  async findOrCreateByPhone(phone: string, locale: Locale): Promise<{ user: User; isNew: boolean }> {
    const [created] = await this.db.insert(users).values({ phone, locale }).onConflictDoNothing({ target: users.phone }).returning();
    if (created) return { user: toUser(created), isNew: true };
    const [existing] = await this.db.select().from(users).where(eq(users.phone, phone));
    return { user: toUser(existing), isNew: false };
  }

  async update(id: string, patch: Partial<Pick<User, 'fullName' | 'avatarKey' | 'locale' | 'activeRole'>>): Promise<User> {
    const [row] = await this.db.update(users).set(patch).where(eq(users.id, id)).returning();
    return toUser(row);
  }
}

type DriverRow = typeof driverProfiles.$inferSelect;
const toDriver = (r: DriverRow): DriverProfile => ({
  userId: r.userId,
  verificationStatus: r.verificationStatus,
  rejectionReason: r.rejectionReason,
  licenseNumber: r.licenseNumber,
  licenseCategories: r.licenseCategories,
  licenseExpiresAt: r.licenseExpiresAt,
  activeVehicleId: r.activeVehicleId,
  rating: r.rating,
  ratingCount: r.ratingCount,
  completedCount: r.completedCount,
  submittedAt: r.submittedAt,
  verifiedAt: r.verifiedAt,
});

@Injectable()
export class DrizzleDriverProfileRepository extends DriverProfileRepository {
  constructor(@Inject(DB) private readonly db: Db) {
    super();
  }

  async find(userId: string): Promise<DriverProfile | null> {
    const [row] = await this.db.select().from(driverProfiles).where(eq(driverProfiles.userId, userId));
    return row ? toDriver(row) : null;
  }

  async ensure(userId: string): Promise<DriverProfile> {
    await this.db.insert(driverProfiles).values({ userId }).onConflictDoNothing();
    return (await this.find(userId))!;
  }
}

@Injectable()
export class DrizzleSessionRepository extends SessionRepository {
  constructor(@Inject(DB) private readonly db: Db) {
    super();
  }

  async upsert(p: Parameters<SessionRepository['upsert']>[0]): Promise<void> {
    const values = {
      id: p.id,
      userId: p.userId,
      deviceId: p.deviceId,
      platform: p.platform,
      appVersion: p.appVersion ?? null,
      fcmToken: p.fcmToken ?? null,
      refreshTokenHash: p.refreshHash,
      expiresAt: p.expiresAt,
    };
    await this.db
      .insert(userDevices)
      .values(values)
      .onConflictDoUpdate({
        target: [userDevices.userId, userDevices.deviceId],
        set: { ...values, revokedAt: null, lastSeenAt: new Date() },
      });
  }

  async rotate(sessionId: string, oldHash: string, newHash: string, expiresAt: Date): Promise<{ userId: string } | null> {
    const [row] = await this.db
      .update(userDevices)
      .set({ refreshTokenHash: newHash, expiresAt, lastSeenAt: new Date() })
      .where(
        and(
          eq(userDevices.id, sessionId),
          eq(userDevices.refreshTokenHash, oldHash),
          isNull(userDevices.revokedAt),
          gt(userDevices.expiresAt, new Date()),
        ),
      )
      .returning({ userId: userDevices.userId });
    return row ?? null;
  }

  async revoke(sessionId: string): Promise<void> {
    await this.db.update(userDevices).set({ revokedAt: new Date() }).where(and(eq(userDevices.id, sessionId), isNull(userDevices.revokedAt)));
  }

  async revokeAllForUser(userId: string): Promise<void> {
    await this.db.update(userDevices).set({ revokedAt: new Date() }).where(and(eq(userDevices.userId, userId), isNull(userDevices.revokedAt)));
  }

  async updateDevice(sessionId: string, patch: { fcmToken?: string; appVersion?: string }): Promise<void> {
    await this.db.update(userDevices).set({ ...patch, lastSeenAt: new Date() }).where(eq(userDevices.id, sessionId));
  }
}
