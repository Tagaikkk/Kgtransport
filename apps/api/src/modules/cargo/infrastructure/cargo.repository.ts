import { Inject, Injectable } from '@nestjs/common';
import { sql } from 'drizzle-orm';
import { DB, Db, DbOrTx } from '../../../infrastructure/db/db.module';
import { isUniqueViolation } from '../../../shared/db-errors';
import { AppError } from '../../../shared/errors/app-error';
import { geoPoint, LatLng } from '../../../shared/geo/geo';
import {
  CLIENT_COLUMNS, ClientCard, ClientRow, DriverCard, numOrNull, PARTY_COLUMNS, PartyRow, toClientCard, toDriverCard, toVehicleCard, VehicleCard,
} from '../../../shared/market/party';
import { CargoStatus, CargoType, OFFER_TTL_MIN, OfferStatus, ORDER_TTL_MIN } from '../domain/cargo';

export interface Place extends LatLng { address: string }

export interface CargoOrder {
  id: string;
  customer: ClientCard;
  categoryCode: string | null;
  pickup: Place;
  dropoff: Place;
  distanceM: number;
  scheduledAt: Date | null;
  cargoType: CargoType;
  description: string | null;
  weightKg: number | null;
  loadersNeeded: number;
  offeredPrice: number;
  finalPrice: number | null;
  driverId: string | null;
  vehicleId: string | null;
  status: CargoStatus;
  expiresAt: Date;
  cancelReason: string | null;
  createdAt: Date;
  offersCount: number;
  /** Для «рядом»: расстояние от водителя до точки погрузки */
  distanceToPickupM?: number;
}

export interface CargoOffer {
  id: string;
  orderId: string;
  price: number;
  etaMinutes: number | null;
  status: OfferStatus;
  expiresAt: Date;
  createdAt: Date;
  driver: DriverCard;
  vehicle: VehicleCard;
}

type OrderRow = ClientRow & {
  id: string; category_code: string | null; pickup_lat: number; pickup_lng: number; pickup_address: string;
  dropoff_lat: number; dropoff_lng: number; dropoff_address: string; distance_m: number; scheduled_at: Date | null;
  cargo_type: CargoType; description: string | null; weight_kg: number | null; loaders_needed: number; offered_price: string;
  final_price: string | null; driver_id: string | null; vehicle_id: string | null; status: CargoStatus; expires_at: Date;
  cancel_reason: string | null; created_at: Date; offers_count: string; distance_to_pickup_m?: number;
};

const ORDER_COLUMNS = sql`
  o.id, o.category_code, ST_Y(o.pickup_point::geometry) AS pickup_lat, ST_X(o.pickup_point::geometry) AS pickup_lng, o.pickup_address,
  ST_Y(o.dropoff_point::geometry) AS dropoff_lat, ST_X(o.dropoff_point::geometry) AS dropoff_lng, o.dropoff_address, o.distance_m,
  o.scheduled_at, o.cargo_type, o.description, o.weight_kg, o.loaders_needed, o.offered_price, o.final_price, o.driver_id, o.vehicle_id,
  -- просроченный поиск показываем как expired, даже если фоновая задача ещё не отработала
  CASE WHEN o.status = 'searching' AND o.expires_at <= now() THEN 'expired'::cargo_order_status ELSE o.status END AS status,
  o.expires_at, o.cancel_reason, o.created_at,
  (SELECT count(*) FROM cargo_offers f WHERE f.order_id = o.id AND f.status = 'active' AND f.expires_at > now()) AS offers_count,
  ${CLIENT_COLUMNS}`;

const toOrder = (r: OrderRow): CargoOrder => ({
  id: r.id,
  customer: toClientCard(r),
  categoryCode: r.category_code,
  pickup: { lat: Number(r.pickup_lat), lng: Number(r.pickup_lng), address: r.pickup_address },
  dropoff: { lat: Number(r.dropoff_lat), lng: Number(r.dropoff_lng), address: r.dropoff_address },
  distanceM: r.distance_m,
  scheduledAt: r.scheduled_at ? new Date(r.scheduled_at) : null,
  cargoType: r.cargo_type,
  description: r.description,
  weightKg: r.weight_kg,
  loadersNeeded: r.loaders_needed,
  offeredPrice: Number(r.offered_price),
  finalPrice: numOrNull(r.final_price),
  driverId: r.driver_id,
  vehicleId: r.vehicle_id,
  status: r.status,
  expiresAt: new Date(r.expires_at),
  cancelReason: r.cancel_reason,
  createdAt: new Date(r.created_at),
  offersCount: Number(r.offers_count),
  ...(r.distance_to_pickup_m !== undefined && { distanceToPickupM: Math.round(Number(r.distance_to_pickup_m)) }),
});

type OfferRow = PartyRow & { id: string; order_id: string; price: string; eta_minutes: number | null; status: OfferStatus; expires_at: Date; created_at: Date };

const OFFER_SELECT = sql`
  SELECT f.id, f.order_id, f.price, f.eta_minutes,
         CASE WHEN f.status = 'active' AND f.expires_at <= now() THEN 'expired'::offer_status ELSE f.status END AS status,
         f.expires_at, f.created_at, ${PARTY_COLUMNS}
    FROM cargo_offers f
    JOIN users u ON u.id = f.driver_id
    LEFT JOIN driver_profiles d ON d.user_id = f.driver_id
    JOIN vehicles v ON v.id = f.vehicle_id`;

const toOffer = (r: OfferRow): CargoOffer => ({
  id: r.id, orderId: r.order_id, price: Number(r.price), etaMinutes: r.eta_minutes, status: r.status,
  expiresAt: new Date(r.expires_at), createdAt: new Date(r.created_at), driver: toDriverCard(r), vehicle: toVehicleCard(r),
});

export interface NewOrder {
  customerId: string; categoryCode: string | null; pickup: Place; dropoff: Place; scheduledAt: Date | null; cargoType: CargoType;
  description: string | null; weightKg: number | null; loadersNeeded: number; offeredPrice: number;
}

export interface LockedOrder {
  id: string; customerId: string; categoryCode: string | null; status: CargoStatus; expiresAt: Date; offeredPrice: number;
  driverId: string | null; vehicleId: string | null; finalPrice: number | null; acceptedOfferId: string | null;
}

@Injectable()
export class CargoRepository {
  constructor(@Inject(DB) private readonly db: Db) {}

  async insertOrder(o: NewOrder): Promise<string> {
    const res = await this.db.execute<{ id: string }>(sql`
      INSERT INTO cargo_orders (customer_id, category_code, pickup_point, pickup_address, dropoff_point, dropoff_address, distance_m,
                                scheduled_at, cargo_type, description, weight_kg, loaders_needed, offered_price, expires_at)
      VALUES (${o.customerId}, ${o.categoryCode}, ${geoPoint(o.pickup)}, ${o.pickup.address}, ${geoPoint(o.dropoff)}, ${o.dropoff.address},
              round(ST_Distance(${geoPoint(o.pickup)}, ${geoPoint(o.dropoff)}))::int, ${o.scheduledAt?.toISOString() ?? null},
              ${o.cargoType}, ${o.description}, ${o.weightKg}, ${o.loadersNeeded}, ${o.offeredPrice},
              now() + make_interval(mins => ${ORDER_TTL_MIN}))
      RETURNING id`);
    return res.rows[0].id;
  }

  async order(id: string): Promise<CargoOrder | null> {
    const res = await this.db.execute<OrderRow>(sql`SELECT ${ORDER_COLUMNS} FROM cargo_orders o JOIN users c ON c.id = o.customer_id WHERE o.id = ${id}`);
    return res.rows[0] ? toOrder(res.rows[0]) : null;
  }

  async customerOrders(customerId: string): Promise<CargoOrder[]> {
    const res = await this.db.execute<OrderRow>(sql`
      SELECT ${ORDER_COLUMNS} FROM cargo_orders o JOIN users c ON c.id = o.customer_id
       WHERE o.customer_id = ${customerId} ORDER BY o.created_at DESC LIMIT 50`);
    return res.rows.map(toOrder);
  }

  async driverJobs(driverId: string): Promise<CargoOrder[]> {
    const res = await this.db.execute<OrderRow>(sql`
      SELECT ${ORDER_COLUMNS} FROM cargo_orders o JOIN users c ON c.id = o.customer_id
       WHERE o.driver_id = ${driverId}
       ORDER BY (o.status IN ('assigned', 'arrived', 'loading', 'in_transit')) DESC, o.created_at DESC LIMIT 50`);
    return res.rows.map(toOrder);
  }

  /** Открытые заказы в радиусе от водителя; категория заказа — любая или совпадает с машиной водителя. */
  async nearby(p: LatLng, radiusM: number, categoryCode: string | null, excludeCustomerId: string): Promise<CargoOrder[]> {
    const res = await this.db.execute<OrderRow>(sql`
      SELECT ${ORDER_COLUMNS}, ST_Distance(o.pickup_point, ${geoPoint(p)}) AS distance_to_pickup_m
        FROM cargo_orders o JOIN users c ON c.id = o.customer_id
       WHERE o.status = 'searching' AND o.expires_at > now() AND o.customer_id <> ${excludeCustomerId}
         AND ST_DWithin(o.pickup_point, ${geoPoint(p)}, ${radiusM})
         ${categoryCode ? sql`AND (o.category_code IS NULL OR o.category_code = ${categoryCode})` : sql``}
       ORDER BY o.pickup_point <-> ${geoPoint(p)} LIMIT 50`);
    return res.rows.map(toOrder);
  }

  async lockOrder(tx: DbOrTx, id: string): Promise<LockedOrder | null> {
    const res = await tx.execute<{
      id: string; customer_id: string; category_code: string | null; status: CargoStatus; expires_at: Date; offered_price: string;
      driver_id: string | null; vehicle_id: string | null; final_price: string | null; accepted_offer_id: string | null;
    }>(sql`SELECT id, customer_id, category_code, status, expires_at, offered_price, driver_id, vehicle_id, final_price, accepted_offer_id
             FROM cargo_orders WHERE id = ${id} FOR UPDATE`);
    const r = res.rows[0];
    return r ? {
      id: r.id, customerId: r.customer_id, categoryCode: r.category_code, status: r.status, expiresAt: new Date(r.expires_at),
      offeredPrice: Number(r.offered_price), driverId: r.driver_id, vehicleId: r.vehicle_id, finalPrice: numOrNull(r.final_price),
      acceptedOfferId: r.accepted_offer_id,
    } : null;
  }

  async raisePrice(tx: DbOrTx, id: string, price: number): Promise<void> {
    await tx.execute(sql`UPDATE cargo_orders SET offered_price = ${price}, expires_at = now() + make_interval(mins => ${ORDER_TTL_MIN}) WHERE id = ${id}`);
  }

  async assign(tx: DbOrTx, orderId: string, offer: { id: string; driverId: string; vehicleId: string; price: number }): Promise<void> {
    await tx.execute(sql`
      UPDATE cargo_orders SET status = 'assigned', driver_id = ${offer.driverId}, vehicle_id = ${offer.vehicleId},
             final_price = ${offer.price}, accepted_offer_id = ${offer.id} WHERE id = ${orderId}`);
    await tx.execute(sql`UPDATE cargo_offers SET status = 'accepted' WHERE id = ${offer.id}`);
    await tx.execute(sql`UPDATE cargo_offers SET status = 'declined' WHERE order_id = ${orderId} AND status = 'active'`);
  }

  async setStatus(tx: DbOrTx, id: string, status: CargoStatus, extra: { cancelledBy?: 'client' | 'driver'; reason?: string | null } = {}): Promise<void> {
    await tx.execute(sql`
      UPDATE cargo_orders SET status = ${status}
        ${extra.cancelledBy ? sql`, cancelled_by = ${extra.cancelledBy}, cancel_reason = ${extra.reason ?? null}` : sql``}
       WHERE id = ${id}`);
  }

  /** Водитель отказался: заказ снова в поиске, его оффер закрыт. */
  async reopen(tx: DbOrTx, id: string): Promise<void> {
    await tx.execute(sql`UPDATE cargo_offers SET status = 'withdrawn' WHERE id = (SELECT accepted_offer_id FROM cargo_orders WHERE id = ${id})`);
    await tx.execute(sql`
      UPDATE cargo_orders SET status = 'searching', driver_id = NULL, vehicle_id = NULL, final_price = NULL, accepted_offer_id = NULL,
             expires_at = now() + make_interval(mins => ${ORDER_TTL_MIN}) WHERE id = ${id}`);
  }

  async closeActiveOffers(tx: DbOrTx, orderId: string, status: OfferStatus): Promise<void> {
    await tx.execute(sql`UPDATE cargo_offers SET status = ${status} WHERE order_id = ${orderId} AND status = 'active'`);
  }

  async insertOffer(tx: DbOrTx, o: { orderId: string; driverId: string; vehicleId: string; price: number; etaMinutes: number | null }): Promise<string> {
    // старый просроченный оффер того же водителя не мешает новому
    await tx.execute(sql`UPDATE cargo_offers SET status = 'expired' WHERE order_id = ${o.orderId} AND driver_id = ${o.driverId} AND status = 'active' AND expires_at <= now()`);
    try {
      const res = await tx.execute<{ id: string }>(sql`
        INSERT INTO cargo_offers (order_id, driver_id, vehicle_id, price, eta_minutes, expires_at)
        VALUES (${o.orderId}, ${o.driverId}, ${o.vehicleId}, ${o.price}, ${o.etaMinutes}, now() + make_interval(mins => ${OFFER_TTL_MIN}))
        RETURNING id`);
      return res.rows[0].id;
    } catch (e) {
      if (isUniqueViolation(e, 'ux_offer_one_active')) throw new AppError('OFFER_ALREADY_SENT', 409);
      throw e;
    }
  }

  async offers(orderId: string, onlyActive: boolean): Promise<CargoOffer[]> {
    const res = await this.db.execute<OfferRow>(sql`
      ${OFFER_SELECT} WHERE f.order_id = ${orderId} ${onlyActive ? sql`AND f.status = 'active' AND f.expires_at > now()` : sql``}
      ORDER BY f.price, f.created_at`);
    return res.rows.map(toOffer);
  }

  async offer(id: string): Promise<CargoOffer | null> {
    const res = await this.db.execute<OfferRow>(sql`${OFFER_SELECT} WHERE f.id = ${id}`);
    return res.rows[0] ? toOffer(res.rows[0]) : null;
  }

  async driverOffers(driverId: string, orderIds: string[]): Promise<Map<string, CargoOffer>> {
    if (!orderIds.length) return new Map();
    const res = await this.db.execute<OfferRow>(sql`
      ${OFFER_SELECT} WHERE f.driver_id = ${driverId} AND f.order_id IN (${sql.join(orderIds.map((id) => sql`${id}`), sql`, `)})
      ORDER BY f.created_at`);
    return new Map(res.rows.map((r) => [r.order_id, toOffer(r)]));
  }

  async lockOffer(tx: DbOrTx, id: string): Promise<{ id: string; orderId: string; driverId: string; vehicleId: string; price: number; status: OfferStatus; expiresAt: Date } | null> {
    const res = await tx.execute<{ id: string; order_id: string; driver_id: string; vehicle_id: string; price: string; status: OfferStatus; expires_at: Date }>(
      sql`SELECT id, order_id, driver_id, vehicle_id, price, status, expires_at FROM cargo_offers WHERE id = ${id} FOR UPDATE`,
    );
    const r = res.rows[0];
    return r ? { id: r.id, orderId: r.order_id, driverId: r.driver_id, vehicleId: r.vehicle_id, price: Number(r.price), status: r.status, expiresAt: new Date(r.expires_at) } : null;
  }

  async setOfferStatus(tx: DbOrTx, id: string, status: OfferStatus): Promise<void> {
    await tx.execute(sql`UPDATE cargo_offers SET status = ${status} WHERE id = ${id}`);
  }

  async hasActiveJob(tx: DbOrTx, driverId: string): Promise<boolean> {
    const res = await tx.execute(sql`SELECT 1 FROM cargo_orders WHERE driver_id = ${driverId} AND status IN ('assigned', 'arrived', 'loading', 'in_transit') LIMIT 1`);
    return res.rows.length > 0;
  }

  async upsertPresence(driverId: string, vehicleId: string, status: 'free' | 'busy' | 'offline', p: LatLng): Promise<void> {
    await this.db.execute(sql`
      INSERT INTO driver_presence (driver_id, vehicle_id, status, location, updated_at)
      VALUES (${driverId}, ${vehicleId}, ${status}, ${geoPoint(p)}, now())
      ON CONFLICT (driver_id) DO UPDATE SET vehicle_id = EXCLUDED.vehicle_id, status = EXCLUDED.status,
             location = EXCLUDED.location, updated_at = now()`);
  }

  async presence(driverId: string): Promise<{ vehicleId: string; categoryCode: string; status: 'free' | 'busy' | 'offline'; location: LatLng; updatedAt: Date } | null> {
    const res = await this.db.execute<{ vehicle_id: string; category_code: string; status: 'free' | 'busy' | 'offline'; lat: number; lng: number; updated_at: Date }>(sql`
      SELECT p.vehicle_id, v.category_code, p.status, ST_Y(p.location::geometry) AS lat, ST_X(p.location::geometry) AS lng, p.updated_at
        FROM driver_presence p JOIN vehicles v ON v.id = p.vehicle_id WHERE p.driver_id = ${driverId}`);
    const r = res.rows[0];
    return r ? { vehicleId: r.vehicle_id, categoryCode: r.category_code, status: r.status, location: { lat: Number(r.lat), lng: Number(r.lng) }, updatedAt: new Date(r.updated_at) } : null;
  }

  async setPresenceStatus(tx: DbOrTx, driverId: string, status: 'free' | 'busy'): Promise<void> {
    await tx.execute(sql`UPDATE driver_presence SET status = ${status}, updated_at = now() WHERE driver_id = ${driverId} AND status <> 'offline'`);
  }

  async incrementCompleted(tx: DbOrTx, driverId: string): Promise<void> {
    await tx.execute(sql`UPDATE driver_profiles SET completed_count = completed_count + 1 WHERE user_id = ${driverId}`);
  }

  /** Фоновая уборка: просроченные заказы и офферы получают финальный статус. */
  async expireStale(): Promise<void> {
    await this.db.execute(sql`UPDATE cargo_offers SET status = 'expired' WHERE status = 'active' AND expires_at <= now()`);
    await this.db.execute(sql`UPDATE cargo_orders SET status = 'expired' WHERE status = 'searching' AND expires_at <= now()`);
  }
}
