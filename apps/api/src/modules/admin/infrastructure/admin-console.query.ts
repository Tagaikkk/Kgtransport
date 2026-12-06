import { Inject, Injectable } from '@nestjs/common';
import { sql } from 'drizzle-orm';
import { DB, Db } from '../../../infrastructure/db/db.module';
import type { ServiceModule } from '../../../infrastructure/db/schema';
import { AppError } from '../../../shared/errors/app-error';

const n = (v: unknown) => Number(v ?? 0);

/** Read-модели админ-панели: дашборд, поиск пользователей, карточка пользователя, лента сделок. */
@Injectable()
export class AdminConsoleQuery {
  constructor(@Inject(DB) private readonly db: Db) {}

  async stats() {
    const res = await this.db.execute<Record<string, string>>(sql`
      SELECT
        (SELECT count(*) FROM users WHERE deleted_at IS NULL) AS users,
        (SELECT count(*) FROM users WHERE created_at >= now() - interval '1 day') AS users_new_24h,
        (SELECT count(*) FROM driver_profiles WHERE verification_status = 'approved') AS drivers_approved,
        (SELECT count(*) FROM driver_profiles WHERE verification_status = 'pending')
          + (SELECT count(*) FROM vehicles WHERE verification_status = 'pending' AND NOT is_archived) AS moderation_queue,
        (SELECT count(*) FROM trips WHERE status = 'scheduled' AND departure_at > now()) AS trips_open,
        (SELECT count(*) FROM bookings WHERE created_at >= now() - interval '1 day') AS bookings_24h,
        (SELECT count(*) FROM cargo_orders WHERE status = 'searching' AND expires_at > now()) AS cargo_searching,
        (SELECT count(*) FROM cargo_orders WHERE status IN ('assigned', 'arrived', 'loading', 'in_transit')) AS cargo_active,
        (SELECT count(*) FROM equipment_listings WHERE is_published) AS listings_published,
        (SELECT count(*) FROM equipment_listings WHERE is_published AND status = 'free') AS listings_free,
        (SELECT count(*) FROM driver_presence WHERE status <> 'offline' AND updated_at > now() - interval '10 minutes') AS drivers_online`);
    return Object.fromEntries(Object.entries(res.rows[0]).map(([k, v]) => [k, n(v)]));
  }

  async users(q: string, limit: number) {
    const term = q.trim();
    const digits = term.replace(/\D/g, '');
    const res = await this.db.execute<Record<string, unknown>>(sql`
      SELECT u.id, u.phone, u.full_name, u.active_role, u.is_blocked, u.created_at, u.client_rating,
             d.verification_status AS driver_status, d.rating AS driver_rating, coalesce(w.balance, 0) AS balance
        FROM users u
        LEFT JOIN driver_profiles d ON d.user_id = u.id
        LEFT JOIN wallets w ON w.user_id = u.id
       WHERE u.deleted_at IS NULL
         ${term ? sql`AND (${digits.length >= 3 ? sql`u.phone LIKE ${'%' + digits + '%'} OR` : sql``} u.full_name ILIKE ${'%' + term + '%'})` : sql``}
       ORDER BY u.created_at DESC LIMIT ${limit}`);
    return res.rows.map((r) => ({ ...r, balance: n(r.balance), client_rating: r.client_rating === null ? null : n(r.client_rating), driver_rating: r.driver_rating === null ? null : n(r.driver_rating) }));
  }

  async user(id: string) {
    const u = await this.db.execute<Record<string, unknown>>(sql`
      SELECT u.id, u.phone, u.full_name, u.locale, u.active_role, u.is_blocked, u.created_at, u.client_rating, u.client_rating_count,
             d.verification_status AS driver_status, d.rating AS driver_rating, d.rating_count AS driver_rating_count, d.completed_count,
             d.license_number, d.license_expires_at, coalesce(w.balance, 0) AS balance
        FROM users u
        LEFT JOIN driver_profiles d ON d.user_id = u.id
        LEFT JOIN wallets w ON w.user_id = u.id
       WHERE u.id = ${id}`);
    if (!u.rows[0]) throw new AppError('NOT_FOUND', 404);
    const [vehicles, ledger, shifts] = await Promise.all([
      this.db.execute(sql`SELECT id, category_code, make, model, plate_number, verification_status, is_archived FROM vehicles WHERE owner_id = ${id} ORDER BY created_at`),
      this.db.execute(sql`
        SELECT e.id, e.amount, e.balance_after, t.type, t.module, t.description, e.created_at
          FROM ledger_entries e JOIN ledger_transactions t ON t.id = e.transaction_id JOIN wallets w ON w.id = e.wallet_id
         WHERE w.user_id = ${id} ORDER BY e.id DESC LIMIT 20`),
      this.db.execute(sql`SELECT module, max(ends_at) AS ends_at FROM driver_shifts WHERE driver_id = ${id} AND ends_at > now() GROUP BY module`),
    ]);
    const row = u.rows[0];
    return {
      ...row,
      balance: n(row.balance),
      vehicles: vehicles.rows,
      ledger: ledger.rows.map((l) => ({ ...l, id: n(l.id), amount: n(l.amount), balance_after: n(l.balance_after) })),
      shifts: shifts.rows,
    };
  }

  async deals(module: ServiceModule, limit: number) {
    const q = {
      intercity: sql`
        SELECT t.id, t.status, t.departure_at AS at, t.price_per_seat AS price, u.phone AS provider_phone,
               (SELECT string_agg(l.name_ru, ' → ' ORDER BY tp.seq) FROM trip_points tp JOIN localities l ON l.id = tp.locality_id WHERE tp.trip_id = t.id) AS title,
               t.seats_total - t.seats_available AS seats_taken, t.seats_total, t.created_at
          FROM trips t JOIN users u ON u.id = t.driver_id ORDER BY t.created_at DESC LIMIT ${limit}`,
      cargo: sql`
        SELECT o.id, CASE WHEN o.status = 'searching' AND o.expires_at <= now() THEN 'expired' ELSE o.status::text END AS status,
               coalesce(o.scheduled_at, o.created_at) AS at, coalesce(o.final_price, o.offered_price) AS price,
               o.pickup_address || ' → ' || o.dropoff_address AS title, c.phone AS customer_phone, u.phone AS provider_phone, o.created_at,
               (SELECT count(*) FROM cargo_offers f WHERE f.order_id = o.id) AS offers
          FROM cargo_orders o JOIN users c ON c.id = o.customer_id LEFT JOIN users u ON u.id = o.driver_id
         ORDER BY o.created_at DESC LIMIT ${limit}`,
      special: sql`
        SELECT r.id, r.status, r.start_at AS at, r.estimated_price AS price, v.make || ' ' || v.model || ' · ' || r.work_address AS title,
               c.phone AS customer_phone, u.phone AS provider_phone, r.created_at
          FROM equipment_requests r JOIN vehicles v ON v.id = r.vehicle_id JOIN users c ON c.id = r.customer_id JOIN users u ON u.id = r.owner_id
         ORDER BY r.created_at DESC LIMIT ${limit}`,
    }[module];
    const res = await this.db.execute<Record<string, unknown>>(q);
    return res.rows.map((r) => ({ ...r, price: n(r.price) }));
  }
}
