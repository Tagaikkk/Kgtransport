-- 0005 — межгород: поездки по маршруту с промежуточными точками, брони мест и посылок.
-- Места списываются при подтверждении брони водителем (pending не блокирует места) и возвращаются при отмене.
-- Упрощение MVP: места считаются на весь рейс, без учёта сегментов маршрута.

CREATE TYPE trip_status    AS ENUM ('scheduled', 'in_progress', 'completed', 'cancelled');
CREATE TYPE booking_kind   AS ENUM ('seat', 'parcel');
CREATE TYPE booking_status AS ENUM ('pending', 'confirmed', 'rejected', 'cancelled_by_passenger',
                                    'cancelled_by_driver', 'completed', 'no_show');

CREATE TABLE trips (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  driver_id       uuid NOT NULL REFERENCES users(id),
  vehicle_id      uuid NOT NULL,
  departure_at    timestamptz NOT NULL,
  seats_total     smallint NOT NULL CHECK (seats_total BETWEEN 1 AND 20),
  seats_available smallint NOT NULL,
  price_per_seat  bigint NOT NULL CHECK (price_per_seat > 0),
  accepts_parcels boolean NOT NULL DEFAULT false,
  parcel_price    bigint CHECK (parcel_price > 0),
  pickup_address  varchar(255),
  pickup_point    geography(Point, 4326),
  comment         varchar(500),
  status          trip_status NOT NULL DEFAULT 'scheduled',
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (vehicle_id, driver_id) REFERENCES vehicles (id, owner_id),
  CHECK (seats_available BETWEEN 0 AND seats_total),
  CHECK (NOT accepts_parcels OR parcel_price IS NOT NULL)
);
CREATE INDEX ix_trips_open   ON trips (departure_at) WHERE status = 'scheduled';
CREATE INDEX ix_trips_driver ON trips (driver_id, departure_at DESC);
CREATE TRIGGER trg_trips_updated_at BEFORE UPDATE ON trips FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- seq 0 = откуда, max = куда, между — сёла по пути. Цена сегмента = price_from_origin[to] − price_from_origin[from].
CREATE TABLE trip_points (
  trip_id           uuid NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
  seq               smallint NOT NULL CHECK (seq >= 0),
  locality_id       int NOT NULL REFERENCES localities(id),
  price_from_origin bigint NOT NULL CHECK (price_from_origin >= 0),
  PRIMARY KEY (trip_id, seq),
  UNIQUE (trip_id, locality_id)
);
CREATE INDEX ix_trip_points_locality ON trip_points (locality_id, trip_id);

CREATE TABLE bookings (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  trip_id          uuid NOT NULL REFERENCES trips(id),
  passenger_id     uuid NOT NULL REFERENCES users(id),
  kind             booking_kind NOT NULL DEFAULT 'seat',
  from_seq         smallint NOT NULL,
  to_seq           smallint NOT NULL,
  seats            smallint NOT NULL DEFAULT 0,
  price_total      bigint NOT NULL CHECK (price_total > 0),
  parcel_description varchar(255),
  recipient_name   varchar(120),
  recipient_phone  varchar(13),
  comment          varchar(500),
  status           booking_status NOT NULL DEFAULT 'pending',
  decided_at       timestamptz,
  created_at       timestamptz NOT NULL DEFAULT now(),
  updated_at       timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (trip_id, from_seq) REFERENCES trip_points (trip_id, seq),
  FOREIGN KEY (trip_id, to_seq)   REFERENCES trip_points (trip_id, seq),
  CHECK (from_seq < to_seq),
  CHECK ((kind = 'seat' AND seats BETWEEN 1 AND 8 AND parcel_description IS NULL)
      OR (kind = 'parcel' AND seats = 0 AND parcel_description IS NOT NULL AND recipient_phone IS NOT NULL))
);
CREATE UNIQUE INDEX ux_booking_one_active ON bookings (trip_id, passenger_id, kind) WHERE status IN ('pending', 'confirmed');
CREATE INDEX ix_bookings_passenger ON bookings (passenger_id, created_at DESC);
CREATE INDEX ix_bookings_trip      ON bookings (trip_id);
CREATE TRIGGER trg_bookings_updated_at BEFORE UPDATE ON bookings FOR EACH ROW EXECUTE FUNCTION set_updated_at();
