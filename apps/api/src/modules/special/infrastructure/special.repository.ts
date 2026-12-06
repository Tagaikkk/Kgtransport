import { Inject, Injectable } from '@nestjs/common';
import { sql } from 'drizzle-orm';
import { DB, Db, DbOrTx } from '../../../infrastructure/db/db.module';
import { isUniqueViolation } from '../../../shared/db-errors';
import { AppError } from '../../../shared/errors/app-error';
import { geoPoint, LatLng } from '../../../shared/geo/geo';
import {
  CLIENT_COLUMNS, ClientCard, ClientRow, DriverCard, numOrNull, PARTY_COLUMNS, PartyRow, toClientCard, toDriverCard, toVehicleCard, VehicleCard,
} from '../../../shared/market/party';
import { EquipmentStatus, RequestStatus } from '../domain/equipment';

export interface Specs { payloadKg: number | null; liftCapacityT: number | null; boomReachM: number | null; bucketVolumeM3: number | null }

export interface Listing {
  vehicleId: string;
  base: LatLng & { address: string | null };
  serviceRadiusKm: number;
  pricePerHour: number | null;
  pricePerShift: number | null;
  minHours: number;
  withOperator: boolean;
  description: string | null;
  status: EquipmentStatus;
  isPublished: boolean;
  updatedAt: Date;
  specs: Specs;
  owner: DriverCard;
  vehicle: VehicleCard;
  /** Для поиска: расстояние от точки работ и подаёт ли владелец туда технику */
  distanceM?: number;
  servesPoint?: boolean;
}

export interface EquipmentRequest {
  id: string;
  vehicleId: string;
  ownerId: string;
  customer: ClientCard;
  work: LatLng & { address: string };
  startAt: Date;
  hours: number;
  comment: string | null;
  estimatedPrice: number;
  status: RequestStatus;
  rejectReason: string | null;
  createdAt: Date;
}

type ListingRow = PartyRow & {
  base_lat: number; base_lng: number; base_address: string | null; service_radius_km: number; price_per_hour: string | null;
  price_per_shift: string | null; min_hours: number; with_operator: boolean; description: string | null; status: EquipmentStatus;
  is_published: boolean; updated_at: Date; payload_kg: number | null; lift_capacity_t: string | null; boom_reach_m: string | null;
  bucket_volume_m3: string | null; distance_m?: number;
};

const LISTING_SELECT = sql`
  SELECT ST_Y(l.base_location::geometry) AS base_lat, ST_X(l.base_location::geometry) AS base_lng, l.base_address, l.service_radius_km,
         l.price_per_hour, l.price_per_shift, l.min_hours, l.with_operator, l.description, l.status, l.is_published, l.updated_at,
         v.payload_kg, v.lift_capacity_t, v.boom_reach_m, v.bucket_volume_m3, ${PARTY_COLUMNS}`;

const LISTING_FROM = sql`
  FROM equipment_listings l
  JOIN vehicles v ON v.id = l.vehicle_id
  JOIN users u ON u.id = l.owner_id
  LEFT JOIN driver_profiles d ON d.user_id = l.owner_id`;

const toListing = (r: ListingRow): Listing => ({
  vehicleId: r.vehicle_id,
  base: { lat: Number(r.base_lat), lng: Number(r.base_lng), address: r.base_address },
  serviceRadiusKm: r.service_radius_km,
  pricePerHour: numOrNull(r.price_per_hour),
  pricePerShift: numOrNull(r.price_per_shift),
  minHours: r.min_hours,
  withOperator: r.with_operator,
  description: r.description,
  status: r.status,
  isPublished: r.is_published,
  updatedAt: new Date(r.updated_at),
  specs: {
    payloadKg: r.payload_kg, liftCapacityT: numOrNull(r.lift_capacity_t), boomReachM: numOrNull(r.boom_reach_m), bucketVolumeM3: numOrNull(r.bucket_volume_m3),
  },
  owner: toDriverCard(r),
  vehicle: toVehicleCard(r),
  ...(r.distance_m !== undefined && {
    distanceM: Math.round(Number(r.distance_m)),
    servesPoint: Number(r.distance_m) <= r.service_radius_km * 1000,
  }),
});

type RequestRow = ClientRow & {
  id: string; vehicle_id: string; owner_id: string; work_lat: number; work_lng: number; work_address: string; start_at: Date;
  hours: number; comment: string | null; estimated_price: string; status: RequestStatus; reject_reason: string | null; created_at: Date;
};

const REQUEST_SELECT = sql`
  SELECT r.id, r.vehicle_id, r.owner_id, ST_Y(r.work_point::geometry) AS work_lat, ST_X(r.work_point::geometry) AS work_lng,
         r.work_address, r.start_at, r.hours, r.comment, r.estimated_price, r.status, r.reject_reason, r.created_at, ${CLIENT_COLUMNS}
    FROM equipment_requests r JOIN users c ON c.id = r.customer_id`;

const toRequest = (r: RequestRow): EquipmentRequest => ({
  id: r.id, vehicleId: r.vehicle_id, ownerId: r.owner_id, customer: toClientCard(r),
  work: { lat: Number(r.work_lat), lng: Number(r.work_lng), address: r.work_address }, startAt: new Date(r.start_at), hours: r.hours,
  comment: r.comment, estimatedPrice: Number(r.estimated_price), status: r.status, rejectReason: r.reject_reason, createdAt: new Date(r.created_at),
});

export interface ListingInput {
  base: LatLng & { address: string | null };
  serviceRadiusKm: number;
  pricePerHour: number | null;
  pricePerShift: number | null;
  minHours: number;
  withOperator: boolean;
  description: string | null;
  isPublished: boolean;
}

export interface SearchQuery {
  point: LatLng;
  radiusKm: number;
  categoryCode: string | null;
  minLiftT: number | null;
  minBoomM: number | null;
  minBucketM3: number | null;
  minPayloadKg: number | null;
  onlyFree: boolean;
  onlyServing: boolean;
}

@Injectable()
export class SpecialRepository {
  constructor(@Inject(DB) private readonly db: Db) {}

  async upsertListing(ownerId: string, vehicleId: string, l: ListingInput): Promise<void> {
    await this.db.execute(sql`
      INSERT INTO equipment_listings (vehicle_id, owner_id, base_location, base_address, service_radius_km, price_per_hour, price_per_shift,
                                      min_hours, with_operator, description, is_published)
      VALUES (${vehicleId}, ${ownerId}, ${geoPoint(l.base)}, ${l.base.address}, ${l.serviceRadiusKm}, ${l.pricePerHour}, ${l.pricePerShift},
              ${l.minHours}, ${l.withOperator}, ${l.description}, ${l.isPublished})
      ON CONFLICT (vehicle_id) DO UPDATE SET base_location = EXCLUDED.base_location, base_address = EXCLUDED.base_address,
             service_radius_km = EXCLUDED.service_radius_km, price_per_hour = EXCLUDED.price_per_hour, price_per_shift = EXCLUDED.price_per_shift,
             min_hours = EXCLUDED.min_hours, with_operator = EXCLUDED.with_operator, description = EXCLUDED.description,
             is_published = EXCLUDED.is_published`);
  }

  async setStatus(tx: DbOrTx, vehicleId: string, status: EquipmentStatus): Promise<boolean> {
    const res = await tx.execute(sql`UPDATE equipment_listings SET status = ${status} WHERE vehicle_id = ${vehicleId} RETURNING vehicle_id`);
    return res.rows.length > 0;
  }

  async listing(vehicleId: string, tx: DbOrTx = this.db): Promise<Listing | null> {
    const res = await tx.execute<ListingRow>(sql`${LISTING_SELECT} ${LISTING_FROM} WHERE l.vehicle_id = ${vehicleId}`);
    return res.rows[0] ? toListing(res.rows[0]) : null;
  }

  async listingPhotos(vehicleId: string): Promise<string[]> {
    const res = await this.db.execute<{ file_key: string }>(sql`SELECT file_key FROM vehicle_photos WHERE vehicle_id = ${vehicleId} ORDER BY sort_order, created_at`);
    return res.rows.map((r) => r.file_key);
  }

  async ownerListings(ownerId: string): Promise<Listing[]> {
    const res = await this.db.execute<ListingRow>(sql`${LISTING_SELECT} ${LISTING_FROM} WHERE l.owner_id = ${ownerId} ORDER BY v.created_at`);
    return res.rows.map(toListing);
  }

  /** Карта: опубликованные карточки одобренных машин в радиусе; фильтры по характеристикам — по типизированным колонкам. */
  async search(q: SearchQuery): Promise<Listing[]> {
    const p = geoPoint(q.point);
    const res = await this.db.execute<ListingRow>(sql`
      ${LISTING_SELECT}, ST_Distance(l.base_location, ${p}) AS distance_m
      ${LISTING_FROM}
       WHERE l.is_published AND v.verification_status = 'approved' AND NOT v.is_archived AND NOT u.is_blocked
         AND ST_DWithin(l.base_location, ${p}, ${q.radiusKm * 1000})
         ${q.categoryCode ? sql`AND v.category_code = ${q.categoryCode}` : sql``}
         ${q.minLiftT !== null ? sql`AND v.lift_capacity_t >= ${q.minLiftT}` : sql``}
         ${q.minBoomM !== null ? sql`AND v.boom_reach_m >= ${q.minBoomM}` : sql``}
         ${q.minBucketM3 !== null ? sql`AND v.bucket_volume_m3 >= ${q.minBucketM3}` : sql``}
         ${q.minPayloadKg !== null ? sql`AND v.payload_kg >= ${q.minPayloadKg}` : sql``}
         ${q.onlyFree ? sql`AND l.status = 'free'` : sql`AND l.status <> 'offline'`}
         ${q.onlyServing ? sql`AND ST_DWithin(l.base_location, ${p}, l.service_radius_km * 1000)` : sql``}
       ORDER BY (l.status = 'free') DESC, l.base_location <-> ${p}
       LIMIT 200`);
    return res.rows.map(toListing);
  }

  async insertRequest(r: { customerId: string; vehicleId: string; ownerId: string; work: LatLng & { address: string }; startAt: Date; hours: number; comment: string | null; estimatedPrice: number }): Promise<string> {
    try {
      const res = await this.db.execute<{ id: string }>(sql`
        INSERT INTO equipment_requests (customer_id, vehicle_id, owner_id, work_point, work_address, start_at, hours, comment, estimated_price)
        VALUES (${r.customerId}, ${r.vehicleId}, ${r.ownerId}, ${geoPoint(r.work)}, ${r.work.address}, ${r.startAt.toISOString()}, ${r.hours},
                ${r.comment}, ${r.estimatedPrice})
        RETURNING id`);
      return res.rows[0].id;
    } catch (e) {
      if (isUniqueViolation(e, 'ux_eq_req_one_pending')) throw new AppError('REQUEST_ALREADY_EXISTS', 409);
      throw e;
    }
  }

  async request(id: string): Promise<EquipmentRequest | null> {
    const res = await this.db.execute<RequestRow>(sql`${REQUEST_SELECT} WHERE r.id = ${id}`);
    return res.rows[0] ? toRequest(res.rows[0]) : null;
  }

  async lockRequest(tx: DbOrTx, id: string): Promise<{ id: string; customerId: string; ownerId: string; vehicleId: string; status: RequestStatus; estimatedPrice: number; categoryCode: string } | null> {
    const res = await tx.execute<{ id: string; customer_id: string; owner_id: string; vehicle_id: string; status: RequestStatus; estimated_price: string; category_code: string }>(sql`
      SELECT r.id, r.customer_id, r.owner_id, r.vehicle_id, r.status, r.estimated_price, v.category_code
        FROM equipment_requests r JOIN vehicles v ON v.id = r.vehicle_id WHERE r.id = ${id} FOR UPDATE OF r`);
    const r = res.rows[0];
    return r ? { id: r.id, customerId: r.customer_id, ownerId: r.owner_id, vehicleId: r.vehicle_id, status: r.status, estimatedPrice: Number(r.estimated_price), categoryCode: r.category_code } : null;
  }

  async setRequestStatus(tx: DbOrTx, id: string, status: RequestStatus, rejectReason: string | null = null): Promise<void> {
    await tx.execute(sql`UPDATE equipment_requests SET status = ${status}, reject_reason = coalesce(${rejectReason}, reject_reason) WHERE id = ${id}`);
  }

  async ownerRequests(ownerId: string): Promise<EquipmentRequest[]> {
    const res = await this.db.execute<RequestRow>(sql`${REQUEST_SELECT} WHERE r.owner_id = ${ownerId}
      ORDER BY (r.status IN ('pending', 'accepted', 'in_progress')) DESC, r.created_at DESC LIMIT 50`);
    return res.rows.map(toRequest);
  }

  async customerRequests(customerId: string): Promise<EquipmentRequest[]> {
    const res = await this.db.execute<RequestRow>(sql`${REQUEST_SELECT} WHERE r.customer_id = ${customerId} ORDER BY r.created_at DESC LIMIT 50`);
    return res.rows.map(toRequest);
  }

  async incrementCompleted(tx: DbOrTx, ownerId: string): Promise<void> {
    await tx.execute(sql`UPDATE driver_profiles SET completed_count = completed_count + 1 WHERE user_id = ${ownerId}`);
  }
}
