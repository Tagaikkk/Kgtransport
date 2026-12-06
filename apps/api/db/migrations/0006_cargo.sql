-- 0006 — грузоперевозки, аукцион в стиле InDrive: заказчик называет цену, водители рядом принимают или предлагают свою.
-- «Рядом» = водитель отметил присутствие (driver_presence) не дальше radius от точки погрузки.

CREATE TYPE presence_status    AS ENUM ('offline', 'free', 'busy');
CREATE TYPE cargo_order_status AS ENUM ('searching', 'assigned', 'arrived', 'loading', 'in_transit',
                                        'completed', 'cancelled', 'expired');
CREATE TYPE offer_status       AS ENUM ('active', 'accepted', 'declined', 'withdrawn', 'expired');

CREATE TABLE cargo_orders (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id       uuid NOT NULL REFERENCES users(id),
  category_code     varchar(32) REFERENCES vehicle_categories(code),   -- NULL = любой грузовой транспорт
  pickup_point      geography(Point, 4326) NOT NULL,
  pickup_address    varchar(255) NOT NULL,
  dropoff_point     geography(Point, 4326) NOT NULL,
  dropoff_address   varchar(255) NOT NULL,
  distance_m        int NOT NULL,                                      -- по прямой; OSRM — позже
  scheduled_at      timestamptz,                                       -- NULL = «сейчас»
  cargo_type        varchar(16) NOT NULL CHECK (cargo_type IN ('moving', 'construction', 'furniture', 'appliances', 'food', 'other')),
  description       varchar(500),
  weight_kg         int CHECK (weight_kg > 0),
  loaders_needed    smallint NOT NULL DEFAULT 0 CHECK (loaders_needed BETWEEN 0 AND 10),
  offered_price     bigint NOT NULL CHECK (offered_price > 0),
  final_price       bigint,
  driver_id         uuid REFERENCES users(id),
  vehicle_id        uuid REFERENCES vehicles(id),
  accepted_offer_id uuid,
  status            cargo_order_status NOT NULL DEFAULT 'searching',
  expires_at        timestamptz NOT NULL,
  cancelled_by      user_role,
  cancel_reason     varchar(255),
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  CHECK (status IN ('searching', 'cancelled', 'expired') OR driver_id IS NOT NULL)
);
CREATE INDEX ix_cargo_open_geo ON cargo_orders USING gist (pickup_point) WHERE status = 'searching';
CREATE INDEX ix_cargo_customer ON cargo_orders (customer_id, created_at DESC);
CREATE INDEX ix_cargo_driver   ON cargo_orders (driver_id, created_at DESC) WHERE driver_id IS NOT NULL;
CREATE TRIGGER trg_cargo_orders_updated_at BEFORE UPDATE ON cargo_orders FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE cargo_offers (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id    uuid NOT NULL REFERENCES cargo_orders(id),
  driver_id   uuid NOT NULL REFERENCES users(id),
  vehicle_id  uuid NOT NULL,
  price       bigint NOT NULL CHECK (price > 0),
  eta_minutes smallint CHECK (eta_minutes BETWEEN 1 AND 600),
  status      offer_status NOT NULL DEFAULT 'active',
  expires_at  timestamptz NOT NULL,
  created_at  timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (vehicle_id, driver_id) REFERENCES vehicles (id, owner_id)
);
CREATE UNIQUE INDEX ux_offer_one_active ON cargo_offers (order_id, driver_id) WHERE status = 'active';
CREATE INDEX ix_offers_order ON cargo_offers (order_id, created_at);
ALTER TABLE cargo_orders ADD CONSTRAINT fk_cargo_accepted_offer FOREIGN KEY (accepted_offer_id) REFERENCES cargo_offers(id);

CREATE TABLE driver_presence (
  driver_id  uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  vehicle_id uuid NOT NULL,
  status     presence_status NOT NULL DEFAULT 'offline',
  location   geography(Point, 4326) NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (vehicle_id, driver_id) REFERENCES vehicles (id, owner_id)
);
CREATE INDEX ix_presence_geo ON driver_presence USING gist (location) WHERE status <> 'offline';
