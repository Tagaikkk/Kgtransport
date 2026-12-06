import { Inject, Injectable } from '@nestjs/common';
import { sql } from 'drizzle-orm';
import { DB, Db, DbOrTx } from '../../../infrastructure/db/db.module';
import { isUniqueViolation } from '../../../shared/db-errors';
import { AppError } from '../../../shared/errors/app-error';
import { LatLng } from '../../../shared/geo/geo';
import { BookingKind, BookingStatus, RoutePoint, TripStatus } from '../domain/route';

export interface PlaceName { id: number; nameRu: string; nameKy: string }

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

export interface TripView {
  id: string;
  departureAt: Date;
  status: TripStatus;
  seatsTotal: number;
  seatsAvailable: number;
  pricePerSeat: number;
  acceptsParcels: boolean;
  parcelPrice: number | null;
  pickupAddress: string | null;
  pickupPoint: LatLng | null;
  comment: string | null;
  route: (RoutePoint & { place: PlaceName })[];
  driver: DriverCard;
  vehicle: VehicleCard;
}

export interface BookingView {
  id: string;
  tripId: string;
  kind: BookingKind;
  status: BookingStatus;
  fromSeq: number;
  toSeq: number;
  seats: number;
  priceTotal: number;
  parcelDescription: string | null;
  recipientName: string | null;
  recipientPhone: string | null;
  comment: string | null;
  createdAt: Date;
  passenger: { id: string; name: string | null; phone: string; rating: number | null; ratingCount: number };
}

export interface LockedTrip {
  id: string; driverId: string; vehicleId: string; categoryCode: string; status: TripStatus; departureAt: Date;
  seatsAvailable: number; acceptsParcels: boolean; parcelPrice: number | null;
}

export interface LockedBooking {
  id: string; tripId: string; passengerId: string; driverId: string; kind: BookingKind; status: BookingStatus;
  seats: number; priceTotal: number; tripStatus: TripStatus; categoryCode: string;
}

const num = (v: unknown) => (v === null || v === undefined ? null : Number(v));

/** Общие колонки карточки водителя и машины: алиасы u (users), d (driver_profiles), v (vehicles). */
const PARTY_COLUMNS = sql`
  u.id AS driver_id, u.full_name AS driver_name, u.phone AS driver_phone,
  d.rating AS driver_rating, d.rating_count AS driver_rating_count, d.completed_count AS driver_completed,
  v.id AS vehicle_id, v.category_code, v.make, v.model, v.color, v.plate_number,
  (SELECT p.file_key FROM vehicle_photos p WHERE p.vehicle_id = v.id ORDER BY p.sort_order, p.created_at LIMIT 1) AS photo_key`;

type PartyRow = {
  driver_id: string; driver_name: string | null; driver_phone: string; driver_rating: string | null; driver_rating_count: number;
  driver_completed: number; vehicle_id: string; category_code: string; make: string; model: string; color: string | null;
  plate_number: string; photo_key: string | null;
};

export const toDriverCard = (r: PartyRow): DriverCard => ({
  id: r.driver_id, name: r.driver_name, phone: r.driver_phone, rating: num(r.driver_rating),
  ratingCount: r.driver_rating_count ?? 0, completedCount: r.driver_completed ?? 0,
});

export const toVehicleCard = (r: PartyRow): VehicleCard => ({
  id: r.vehicle_id, categoryCode: r.category_code, make: r.make, model: r.model, color: r.color, plateNumber: r.plate_number, photoKey: r.photo_key,
});

type TripRow = PartyRow & {
  id: string; departure_at: Date; status: TripStatus; seats_total: number; seats_available: number; price_per_seat: string;
  accepts_parcels: boolean; parcel_price: string | null; pickup_address: string | null; pickup_lat: number | null; pickup_lng: number | null;
  comment: string | null; route: { seq: number; locality_id: number; price_from_origin: number; name_ru: string; name_ky: string }[];
};

const TRIP_SELECT = sql`
  SELECT t.id, t.departure_at, t.status, t.seats_total, t.seats_available, t.price_per_seat, t.accepts_parcels, t.parcel_price,
         t.pickup_address, ST_Y(t.pickup_point::geometry) AS pickup_lat, ST_X(t.pickup_point::geometry) AS pickup_lng, t.comment,
         (SELECT json_agg(json_build_object('seq', tp.seq, 'locality_id', tp.locality_id, 'price_from_origin', tp.price_from_origin,
                                            'name_ru', l.name_ru, 'name_ky', l.name_ky) ORDER BY tp.seq)
            FROM trip_points tp JOIN localities l ON l.id = tp.locality_id WHERE tp.trip_id = t.id) AS route,
         ${PARTY_COLUMNS}
    FROM trips t
    JOIN users u ON u.id = t.driver_id
    LEFT JOIN driver_profiles d ON d.user_id = t.driver_id
    JOIN vehicles v ON v.id = t.vehicle_id`;

const toTrip = (r: TripRow): TripView => ({
  id: r.id,
  departureAt: new Date(r.departure_at),
  status: r.status,
  seatsTotal: r.seats_total,
  seatsAvailable: r.seats_available,
  pricePerSeat: Number(r.price_per_seat),
  acceptsParcels: r.accepts_parcels,
  parcelPrice: num(r.parcel_price),
  pickupAddress: r.pickup_address,
  pickupPoint: r.pickup_lat === null ? null : { lat: Number(r.pickup_lat), lng: Number(r.pickup_lng) },
  comment: r.comment,
  route: r.route.map((p) => ({
    seq: p.seq, localityId: p.locality_id, priceFromOrigin: Number(p.price_from_origin),
    place: { id: p.locality_id, nameRu: p.name_ru, nameKy: p.name_ky },
  })),
  driver: toDriverCard(r),
  vehicle: toVehicleCard(r),
});

type BookingRow = {
  id: string; trip_id: string; kind: BookingKind; status: BookingStatus; from_seq: number; to_seq: number; seats: number;
  price_total: string; parcel_description: string | null; recipient_name: string | null; recipient_phone: string | null;
  comment: string | null; created_at: Date; passenger_id: string; passenger_name: string | null; passenger_phone: string;
  passenger_rating: string | null; passenger_rating_count: number;
};

const BOOKING_SELECT = sql`
  SELECT b.id, b.trip_id, b.kind, b.status, b.from_seq, b.to_seq, b.seats, b.price_total, b.parcel_description,
         b.recipient_name, b.recipient_phone, b.comment, b.created_at,
         p.id AS passenger_id, p.full_name AS passenger_name, p.phone AS passenger_phone,
         p.client_rating AS passenger_rating, p.client_rating_count AS passenger_rating_count
    FROM bookings b JOIN users p ON p.id = b.passenger_id`;

const toBooking = (r: BookingRow): BookingView => ({
  id: r.id, tripId: r.trip_id, kind: r.kind, status: r.status, fromSeq: r.from_seq, toSeq: r.to_seq, seats: r.seats,
  priceTotal: Number(r.price_total), parcelDescription: r.parcel_description, recipientName: r.recipient_name,
  recipientPhone: r.recipient_phone, comment: r.comment, createdAt: new Date(r.created_at),
  passenger: { id: r.passenger_id, name: r.passenger_name, phone: r.passenger_phone, rating: num(r.passenger_rating), ratingCount: r.passenger_rating_count },
});

export interface NewTrip {
  driverId: string; vehicleId: string; departureAt: Date; seatsTotal: number; pricePerSeat: number; acceptsParcels: boolean;
  parcelPrice: number | null; pickupAddress: string | null; pickupPoint: LatLng | null; comment: string | null;
}

export interface NewBooking {
  tripId: string; passengerId: string; kind: BookingKind; fromSeq: number; toSeq: number; seats: number; priceTotal: number;
  parcelDescription: string | null; recipientName: string | null; recipientPhone: string | null; comment: string | null;
}

@Injectable()
export class IntercityRepository {
  constructor(@Inject(DB) private readonly db: Db) {}

  async insertTrip(tx: DbOrTx, t: NewTrip, route: RoutePoint[]): Promise<string> {
    const point = t.pickupPoint ? sql`ST_SetSRID(ST_MakePoint(${t.pickupPoint.lng}, ${t.pickupPoint.lat}), 4326)::geography` : sql`NULL`;
    const res = await tx.execute<{ id: string }>(sql`
      INSERT INTO trips (driver_id, vehicle_id, departure_at, seats_total, seats_available, price_per_seat, accepts_parcels,
                         parcel_price, pickup_address, pickup_point, comment)
      VALUES (${t.driverId}, ${t.vehicleId}, ${t.departureAt.toISOString()}, ${t.seatsTotal}, ${t.seatsTotal}, ${t.pricePerSeat},
              ${t.acceptsParcels}, ${t.parcelPrice}, ${t.pickupAddress}, ${point}, ${t.comment})
      RETURNING id`);
    const id = res.rows[0].id;
    for (const p of route) {
      await tx.execute(sql`INSERT INTO trip_points (trip_id, seq, locality_id, price_from_origin) VALUES (${id}, ${p.seq}, ${p.localityId}, ${p.priceFromOrigin})`);
    }
    return id;
  }

  async trip(id: string): Promise<TripView | null> {
    const res = await this.db.execute<TripRow>(sql`${TRIP_SELECT} WHERE t.id = ${id}`);
    return res.rows[0] ? toTrip(res.rows[0]) : null;
  }

  /** Поиск: поездка проходит через from раньше, чем через to; день — по времени Бишкека. */
  async search(q: { fromId: number; toId: number; date: string | null; seats: number; parcels: boolean; limit: number }): Promise<TripView[]> {
    const day = q.date
      ? sql`AND t.departure_at >= (${q.date}::date::timestamp AT TIME ZONE 'Asia/Bishkek')
            AND t.departure_at <  ((${q.date}::date + 1)::timestamp AT TIME ZONE 'Asia/Bishkek')`
      : sql`AND t.departure_at < now() + interval '7 days'`;
    const res = await this.db.execute<TripRow>(sql`
      ${TRIP_SELECT}
       WHERE t.status = 'scheduled' AND t.departure_at > now() ${day}
         AND ${q.parcels ? sql`t.accepts_parcels` : sql`t.seats_available >= ${q.seats}`}
         AND EXISTS (SELECT 1 FROM trip_points a JOIN trip_points b ON b.trip_id = a.trip_id
                      WHERE a.trip_id = t.id AND a.locality_id = ${q.fromId} AND b.locality_id = ${q.toId} AND a.seq < b.seq)
       ORDER BY t.departure_at LIMIT ${q.limit}`);
    return res.rows.map(toTrip);
  }

  async driverTrips(driverId: string): Promise<(TripView & { pendingCount: number; confirmedCount: number })[]> {
    const res = await this.db.execute<TripRow & { pending_count: string; confirmed_count: string }>(sql`
      SELECT x.*,
             (SELECT count(*) FROM bookings b WHERE b.trip_id = x.id AND b.status = 'pending') AS pending_count,
             (SELECT count(*) FROM bookings b WHERE b.trip_id = x.id AND b.status = 'confirmed') AS confirmed_count
        FROM (${TRIP_SELECT} WHERE t.driver_id = ${driverId}) x
       ORDER BY (x.status IN ('scheduled', 'in_progress')) DESC, x.departure_at DESC LIMIT 50`);
    return res.rows.map((r) => ({ ...toTrip(r), pendingCount: Number(r.pending_count), confirmedCount: Number(r.confirmed_count) }));
  }

  async tripBookings(tripId: string): Promise<BookingView[]> {
    const res = await this.db.execute<BookingRow>(sql`${BOOKING_SELECT} WHERE b.trip_id = ${tripId} ORDER BY b.created_at`);
    return res.rows.map(toBooking);
  }

  async passengerBookings(passengerId: string): Promise<BookingView[]> {
    const res = await this.db.execute<BookingRow>(sql`${BOOKING_SELECT} WHERE b.passenger_id = ${passengerId} ORDER BY b.created_at DESC LIMIT 50`);
    return res.rows.map(toBooking);
  }

  async booking(id: string): Promise<BookingView | null> {
    const res = await this.db.execute<BookingRow>(sql`${BOOKING_SELECT} WHERE b.id = ${id}`);
    return res.rows[0] ? toBooking(res.rows[0]) : null;
  }

  async lockTrip(tx: DbOrTx, id: string): Promise<LockedTrip | null> {
    const res = await tx.execute<{
      id: string; driver_id: string; vehicle_id: string; category_code: string; status: TripStatus; departure_at: Date;
      seats_available: number; accepts_parcels: boolean; parcel_price: string | null;
    }>(sql`
      SELECT t.id, t.driver_id, t.vehicle_id, v.category_code, t.status, t.departure_at, t.seats_available, t.accepts_parcels, t.parcel_price
        FROM trips t JOIN vehicles v ON v.id = t.vehicle_id WHERE t.id = ${id} FOR UPDATE OF t`);
    const r = res.rows[0];
    return r ? {
      id: r.id, driverId: r.driver_id, vehicleId: r.vehicle_id, categoryCode: r.category_code, status: r.status,
      departureAt: new Date(r.departure_at), seatsAvailable: r.seats_available, acceptsParcels: r.accepts_parcels, parcelPrice: num(r.parcel_price),
    } : null;
  }

  async route(tx: DbOrTx, tripId: string): Promise<RoutePoint[]> {
    const res = await tx.execute<{ seq: number; locality_id: number; price_from_origin: string }>(
      sql`SELECT seq, locality_id, price_from_origin FROM trip_points WHERE trip_id = ${tripId} ORDER BY seq`,
    );
    return res.rows.map((r) => ({ seq: r.seq, localityId: r.locality_id, priceFromOrigin: Number(r.price_from_origin) }));
  }

  async insertBooking(tx: DbOrTx, b: NewBooking): Promise<string> {
    try {
      const res = await tx.execute<{ id: string }>(sql`
        INSERT INTO bookings (trip_id, passenger_id, kind, from_seq, to_seq, seats, price_total, parcel_description,
                              recipient_name, recipient_phone, comment)
        VALUES (${b.tripId}, ${b.passengerId}, ${b.kind}, ${b.fromSeq}, ${b.toSeq}, ${b.seats}, ${b.priceTotal}, ${b.parcelDescription},
                ${b.recipientName}, ${b.recipientPhone}, ${b.comment})
        RETURNING id`);
      return res.rows[0].id;
    } catch (e) {
      if (isUniqueViolation(e, 'ux_booking_one_active')) throw new AppError('BOOKING_ALREADY_EXISTS', 409);
      throw e;
    }
  }

  async lockBooking(tx: DbOrTx, id: string): Promise<LockedBooking | null> {
    const res = await tx.execute<{
      id: string; trip_id: string; passenger_id: string; driver_id: string; kind: BookingKind; status: BookingStatus; seats: number;
      price_total: string; trip_status: TripStatus; category_code: string;
    }>(sql`
      SELECT b.id, b.trip_id, b.passenger_id, t.driver_id, b.kind, b.status, b.seats, b.price_total, t.status AS trip_status, v.category_code
        FROM bookings b JOIN trips t ON t.id = b.trip_id JOIN vehicles v ON v.id = t.vehicle_id
       WHERE b.id = ${id} FOR UPDATE OF b, t`);
    const r = res.rows[0];
    return r ? {
      id: r.id, tripId: r.trip_id, passengerId: r.passenger_id, driverId: r.driver_id, kind: r.kind, status: r.status,
      seats: r.seats, priceTotal: Number(r.price_total), tripStatus: r.trip_status, categoryCode: r.category_code,
    } : null;
  }

  async setBookingStatus(tx: DbOrTx, id: string, status: BookingStatus): Promise<void> {
    await tx.execute(sql`UPDATE bookings SET status = ${status}, decided_at = coalesce(decided_at, now()) WHERE id = ${id}`);
  }

  /** Атомарно занять места; false — мест уже не хватает. */
  async takeSeats(tx: DbOrTx, tripId: string, seats: number): Promise<boolean> {
    if (seats === 0) return true;
    const res = await tx.execute(sql`UPDATE trips SET seats_available = seats_available - ${seats} WHERE id = ${tripId} AND seats_available >= ${seats} RETURNING id`);
    return res.rows.length > 0;
  }

  async returnSeats(tx: DbOrTx, tripId: string, seats: number): Promise<void> {
    if (seats === 0) return;
    await tx.execute(sql`UPDATE trips SET seats_available = least(seats_total, seats_available + ${seats}) WHERE id = ${tripId}`);
  }

  async setTripStatus(tx: DbOrTx, id: string, status: TripStatus): Promise<void> {
    await tx.execute(sql`UPDATE trips SET status = ${status} WHERE id = ${id}`);
  }

  /** Массовая смена статуса броней поездки; возвращает затронутые (для уведомлений). */
  async moveBookings(tx: DbOrTx, tripId: string, from: BookingStatus[], to: BookingStatus): Promise<{ id: string; passengerId: string }[]> {
    const res = await tx.execute<{ id: string; passenger_id: string }>(sql`
      UPDATE bookings SET status = ${to}, decided_at = coalesce(decided_at, now())
       WHERE trip_id = ${tripId} AND status IN (${sql.join(from.map((s) => sql`${s}`), sql`, `)})
       RETURNING id, passenger_id`);
    return res.rows.map((r) => ({ id: r.id, passengerId: r.passenger_id }));
  }

  async incrementCompleted(tx: DbOrTx, driverId: string): Promise<void> {
    await tx.execute(sql`UPDATE driver_profiles SET completed_count = completed_count + 1 WHERE user_id = ${driverId}`);
  }
}
