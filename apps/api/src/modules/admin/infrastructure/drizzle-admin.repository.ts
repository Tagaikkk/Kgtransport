import { Inject, Injectable } from '@nestjs/common';
import { and, eq, isNull } from 'drizzle-orm';
import { DB, Db } from '../../../infrastructure/db/db.module';
import { adminAuditLog, adminUsers, userDevices, users } from '../../../infrastructure/db/schema';
import { AdminRepository, AdminUser } from '../domain/admin';

@Injectable()
export class DrizzleAdminRepository extends AdminRepository {
  constructor(@Inject(DB) private readonly db: Db) {
    super();
  }

  async findByEmail(email: string): Promise<AdminUser | null> {
    const [row] = await this.db.select().from(adminUsers).where(eq(adminUsers.email, email.toLowerCase()));
    return row ?? null;
  }

  async findById(id: string): Promise<AdminUser | null> {
    const [row] = await this.db.select().from(adminUsers).where(eq(adminUsers.id, id));
    return row ?? null;
  }

  async audit(adminId: string, action: string, entityType: string, entityId: string | null, payload?: unknown): Promise<void> {
    await this.db.insert(adminAuditLog).values({ adminId, action, entityType, entityId, payload: payload ?? null });
  }

  async setUserBlocked(userId: string, blocked: boolean): Promise<boolean> {
    return this.db.transaction(async (tx) => {
      const rows = await tx.update(users).set({ isBlocked: blocked }).where(eq(users.id, userId)).returning({ id: users.id });
      if (!rows.length) return false;
      if (blocked) {
        await tx.update(userDevices).set({ revokedAt: new Date() }).where(and(eq(userDevices.userId, userId), isNull(userDevices.revokedAt)));
      }
      return true;
    });
  }
}
