-- 0007 — спецтехника на карте (карточка = одобренная машина спец-категории) и отзывы по всем модулям.

CREATE TYPE equipment_req_status AS ENUM ('pending', 'accepted', 'rejected', 'in_progress', 'completed', 'cancelled');

CREATE TABLE equipment_listings (
  vehicle_id            uuid PRIMARY KEY,
  owner_id              uuid NOT NULL REFERENCES users(id),
  base_location         geography(Point, 4326) NOT NULL,
  base_address          varchar(255),
  service_radius_km     smallint NOT NULL DEFAULT 30 CHECK (service_radius_km BETWEEN 1 AND 500),
  price_per_hour        bigint CHECK (price_per_hour > 0),
  price_per_shift       bigint CHECK (price_per_shift > 0),          -- смена 8 ч
  min_hours             smallint NOT NULL DEFAULT 2 CHECK (min_hours BETWEEN 1 AND 24),
  with_operator         boolean NOT NULL DEFAULT true,
  description           varchar(1000),
  status                presence_status NOT NULL DEFAULT 'free',     -- Свободен / Занят / Офлайн на карте
  is_published          boolean NOT NULL DEFAULT false,
  updated_at            timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (vehicle_id, owner_id) REFERENCES vehicles (id, owner_id) ON DELETE CASCADE,
  CHECK (price_per_hour IS NOT NULL OR price_per_shift IS NOT NULL)
);
CREATE INDEX ix_listings_geo ON equipment_listings USING gist (base_location) WHERE is_published;
CREATE TRIGGER trg_listings_updated_at BEFORE UPDATE ON equipment_listings FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE equipment_requests (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id    uuid NOT NULL REFERENCES users(id),
  vehicle_id     uuid NOT NULL REFERENCES equipment_listings(vehicle_id),
  owner_id       uuid NOT NULL REFERENCES users(id),
  work_point     geography(Point, 4326) NOT NULL,
  work_address   varchar(255) NOT NULL,
  start_at       timestamptz NOT NULL,
  hours          smallint NOT NULL CHECK (hours BETWEEN 1 AND 240),
  comment        varchar(500),
  estimated_price bigint NOT NULL CHECK (estimated_price > 0),
  status         equipment_req_status NOT NULL DEFAULT 'pending',
  reject_reason  varchar(255),
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now(),
  CHECK (customer_id <> owner_id)
);
CREATE UNIQUE INDEX ux_eq_req_one_pending ON equipment_requests (vehicle_id, customer_id) WHERE status = 'pending';
CREATE INDEX ix_eq_req_owner    ON equipment_requests (owner_id, created_at DESC);
CREATE INDEX ix_eq_req_customer ON equipment_requests (customer_id, created_at DESC);
CREATE TRIGGER trg_eq_req_updated_at BEFORE UPDATE ON equipment_requests FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE reviews (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  module      service_module NOT NULL,
  entity_id   uuid NOT NULL,                     -- booking / cargo_order / equipment_request
  author_id   uuid NOT NULL REFERENCES users(id),
  target_id   uuid NOT NULL REFERENCES users(id),
  target_role user_role NOT NULL,
  rating      smallint NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment     varchar(1000),
  created_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE (module, entity_id, author_id),
  CHECK (author_id <> target_id)
);
CREATE INDEX ix_reviews_target ON reviews (target_id, target_role, created_at DESC);
