import { Inject, Injectable } from '@nestjs/common';
import { sql } from 'drizzle-orm';
import { DB, Db, DbOrTx } from '../../../infrastructure/db/db.module';
import type { ServiceModule, UserRole } from '../../../infrastructure/db/schema';
import { isUniqueViolation } from '../../../shared/db-errors';
import { AppError } from '../../../shared/errors/app-error';

/** Стороны сделки: customer — пассажир/заказчик, provider — водитель/владелец техники. */
const PARTIES: Record<ServiceModule, (id: string) => ReturnType<typeof sql>> = {
  intercity: (id) => sql`SELECT b.passenger_id AS customer, t.driver_id AS provider, b.status = 'completed' AS done
                           FROM bookings b JOIN trips t ON t.id = b.trip_id WHERE b.id = ${id}`,
  cargo: (id) => sql`SELECT customer_id AS customer, driver_id AS provider, status = 'completed' AS done FROM cargo_orders WHERE id = ${id}`,
  special: (id) => sql`SELECT customer_id AS customer, owner_id AS provider, status = 'completed' AS done FROM equipment_requests WHERE id = ${id}`,
};

@Injectable()
export class ReviewsService {
  constructor(@Inject(DB) private readonly db: Db) {}

  /** Отзыв — только участником завершённой сделки, один раз; рейтинг цели пересчитывается сразу. */
  async create(authorId: string, p: { module: ServiceModule; entityId: string; rating: number; comment: string | null }) {
    return this.db.transaction(async (tx) => {
      const res = await tx.execute<{ customer: string; provider: string | null; done: boolean }>(PARTIES[p.module](p.entityId));
      const deal = res.rows[0];
      if (!deal || (deal.customer !== authorId && deal.provider !== authorId)) throw new AppError('NOT_FOUND', 404);
      if (!deal.done || !deal.provider) throw new AppError('REVIEW_NOT_ALLOWED', 422);
      const byCustomer = deal.customer === authorId;
      const targetId = byCustomer ? deal.provider : deal.customer;
      const targetRole: UserRole = byCustomer ? 'driver' : 'client';
      try {
        await tx.execute(sql`
          INSERT INTO reviews (module, entity_id, author_id, target_id, target_role, rating, comment)
          VALUES (${p.module}, ${p.entityId}, ${authorId}, ${targetId}, ${targetRole}, ${p.rating}, ${p.comment})`);
      } catch (e) {
        if (isUniqueViolation(e)) throw new AppError('REVIEW_ALREADY_EXISTS', 409);
        throw e;
      }
      await this.recompute(tx, targetId, targetRole);
      return { targetId, targetRole };
    });
  }

  private async recompute(tx: DbOrTx, userId: string, role: UserRole): Promise<void> {
    const agg = sql`(SELECT round(avg(rating)::numeric, 2) AS r, count(*) AS n FROM reviews WHERE target_id = ${userId} AND target_role = ${role})`;
    if (role === 'driver') {
      await tx.execute(sql`UPDATE driver_profiles d SET rating = a.r, rating_count = a.n FROM ${agg} a WHERE d.user_id = ${userId}`);
    } else {
      await tx.execute(sql`UPDATE users u SET client_rating = a.r, client_rating_count = a.n FROM ${agg} a WHERE u.id = ${userId}`);
    }
  }

  async list(targetId: string, role: UserRole, limit: number) {
    const res = await this.db.execute<{ id: string; module: ServiceModule; rating: number; comment: string | null; author_name: string | null; created_at: Date }>(sql`
      SELECT r.id, r.module, r.rating, r.comment, u.full_name AS author_name, r.created_at
        FROM reviews r JOIN users u ON u.id = r.author_id
       WHERE r.target_id = ${targetId} AND r.target_role = ${role}
       ORDER BY r.created_at DESC LIMIT ${limit}`);
    return res.rows.map((r) => ({ ...r, created_at: new Date(r.created_at).toISOString() }));
  }
}
