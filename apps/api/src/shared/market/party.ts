import { sql } from 'drizzle-orm';
import { StorageService } from '../../infrastructure/storage/storage.service';

/** Карточки сторон сделки — общие для межгорода, грузов и спецтехники. */
export interface DriverCard {
  id: string;
  name: string | null;
  phone: string;
  rating: number | null;
  ratingCount: number;
  completedCount: number;
}

export interface VehicleCard {
  id: string;
  categoryCode: string;
  make: string;
  model: string;
  color: string | null;
  plateNumber: string;
  photoKey: string | null;
}

export interface ClientCard { id: string; name: string | null; phone: string; rating: number | null; ratingCount: number }

/** Колонки карточек водителя и машины; алиасы: u — users, d — driver_profiles, v — vehicles. */
export const PARTY_COLUMNS = sql`
  u.id AS driver_id, u.full_name AS driver_name, u.phone AS driver_phone,
  d.rating AS driver_rating, d.rating_count AS driver_rating_count, d.completed_count AS driver_completed,
  v.id AS vehicle_id, v.category_code, v.make, v.model, v.color, v.plate_number,
  (SELECT p.file_key FROM vehicle_photos p WHERE p.vehicle_id = v.id ORDER BY p.sort_order, p.created_at LIMIT 1) AS photo_key`;

export type PartyRow = {
  driver_id: string; driver_name: string | null; driver_phone: string; driver_rating: string | null; driver_rating_count: number;
  driver_completed: number; vehicle_id: string; category_code: string; make: string; model: string; color: string | null;
  plate_number: string; photo_key: string | null;
};

/** Колонки карточки клиента; алиас c — users. */
export const CLIENT_COLUMNS = sql`c.id AS client_id, c.full_name AS client_name, c.phone AS client_phone,
  c.client_rating AS client_rating, c.client_rating_count AS client_rating_count`;

export type ClientRow = { client_id: string; client_name: string | null; client_phone: string; client_rating: string | null; client_rating_count: number };

export const numOrNull = (v: unknown) => (v === null || v === undefined ? null : Number(v));

export const toDriverCard = (r: PartyRow): DriverCard => ({
  id: r.driver_id, name: r.driver_name, phone: r.driver_phone, rating: numOrNull(r.driver_rating),
  ratingCount: r.driver_rating_count ?? 0, completedCount: r.driver_completed ?? 0,
});

export const toVehicleCard = (r: PartyRow): VehicleCard => ({
  id: r.vehicle_id, categoryCode: r.category_code, make: r.make, model: r.model, color: r.color, plateNumber: r.plate_number, photoKey: r.photo_key,
});

export const toClientCard = (r: ClientRow): ClientCard => ({
  id: r.client_id, name: r.client_name, phone: r.client_phone, rating: numOrNull(r.client_rating), ratingCount: r.client_rating_count ?? 0,
});

/** Телефоны — только сторонам подтверждённой сделки. */
export const presentDriver = (d: DriverCard, showPhone: boolean) => ({
  id: d.id, name: d.name, rating: d.rating, rating_count: d.ratingCount, completed_count: d.completedCount,
  phone: showPhone ? d.phone : null,
});

export const presentVehicle = (v: VehicleCard, storage: StorageService, showPlate: boolean) => ({
  id: v.id, category_code: v.categoryCode, make: v.make, model: v.model, color: v.color,
  plate_number: showPlate ? v.plateNumber : null,
  photo_url: v.photoKey ? storage.publicUrl(v.photoKey) : null,
});

export const presentClient = (c: ClientCard, showPhone: boolean) => ({
  id: c.id, name: c.name, rating: c.rating, rating_count: c.ratingCount, phone: showPhone ? c.phone : null,
});
