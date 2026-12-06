-- =====================================================================
-- KG Transport Platform — MVP schema  (PostgreSQL 16+ / PostGIS 3.4+)
-- Деньги: BIGINT в тыйынах (1 сом = 100 тыйын) — никаких float.
-- Время: timestamptz (хранение UTC, показ Asia/Bishkek, UTC+6).
-- Координаты: geography(Point, 4326) — метры в ST_DWithin без проекций.
-- OTP-коды НЕ в БД: Redis (TTL 120 c, счётчик попыток, rate-limit).
-- =====================================================================
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pg_trgm;     -- нечёткий поиск сёл/городов
CREATE EXTENSION IF NOT EXISTS btree_gist;  -- EXCLUDE: смены водителя не пересекаются

-- ---------------------------- ENUMS ----------------------------------
CREATE TYPE user_role              AS ENUM ('client', 'driver');
CREATE TYPE app_locale             AS ENUM ('ru', 'ky');
CREATE TYPE service_module         AS ENUM ('intercity', 'cargo', 'special');
CREATE TYPE verification_status    AS ENUM ('draft', 'pending', 'approved', 'rejected');
CREATE TYPE document_type          AS ENUM ('driver_license_front', 'driver_license_back',
                                            'vehicle_reg_front', 'vehicle_reg_back',   -- техпаспорт
                                            'selfie_with_license', 'operator_license'); -- удостов. машиниста
CREATE TYPE presence_status        AS ENUM ('offline', 'free', 'busy');
CREATE TYPE trip_status            AS ENUM ('scheduled', 'in_progress', 'completed', 'cancelled');
CREATE TYPE booking_status         AS ENUM ('pending', 'confirmed', 'rejected', 'cancelled_by_passenger',
                                            'cancelled_by_driver', 'completed', 'no_show');
CREATE TYPE parcel_status          AS ENUM ('requested', 'accepted', 'rejected', 'picked_up', 'delivered', 'cancelled');
CREATE TYPE cargo_order_status     AS ENUM ('searching', 'assigned', 'arrived', 'loading', 'in_transit',
                                            'completed', 'cancelled', 'expired');
CREATE TYPE offer_status           AS ENUM ('active', 'accepted', 'declined', 'withdrawn', 'expired');
CREATE TYPE equipment_req_status   AS ENUM ('pending', 'accepted', 'rejected', 'in_progress', 'completed', 'cancelled');
CREATE TYPE wallet_type            AS ENUM ('user', 'platform_revenue', 'gateway_clearing');
CREATE TYPE ledger_tx_type         AS ENUM ('topup', 'shift_purchase', 'commission', 'commission_refund',
                                            'bonus', 'adjustment');
CREATE TYPE payment_status         AS ENUM ('created', 'pending', 'succeeded', 'failed', 'cancelled', 'refunded');

-- ======================= ADMIN (модерация) ===========================
CREATE TABLE admin_users (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email         varchar(120) NOT NULL UNIQUE,
  password_hash text NOT NULL,
  totp_secret   text,                                   -- 2FA обязательна для finance/superadmin
  role          varchar(16) NOT NULL CHECK (role IN ('superadmin', 'moderator', 'support', 'finance')),
  is_active     boolean NOT NULL DEFAULT true,
  created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE admin_audit_log (
  id          bigserial PRIMARY KEY,
  admin_id    uuid NOT NULL REFERENCES admin_users(id),
  action      varchar(64) NOT NULL,                     -- 'document.approve', 'wallet.adjust'
  entity_type varchar(32) NOT NULL,
  entity_id   uuid,
  payload     jsonb,
  created_at  timestamptz NOT NULL DEFAULT now()
);

-- ===================== USERS / AUTH (единый профиль) ==================
CREATE TABLE users (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  phone               varchar(13) NOT NULL UNIQUE CHECK (phone ~ '^\+996[0-9]{9}$'),
  full_name           varchar(120),
  avatar_key          text,                             -- ключ в S3
  locale              app_locale NOT NULL DEFAULT 'ru',
  active_role         user_role  NOT NULL DEFAULT 'client', -- переключатель ролей
  client_rating       numeric(3,2),
  client_rating_count int NOT NULL DEFAULT 0,
  is_blocked          boolean NOT NULL DEFAULT false,
  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now(),
  deleted_at          timestamptz
);

CREATE TABLE user_devices (                              -- сессия = устройство (+ FCM-токен)
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id            uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  device_id          varchar(64) NOT NULL,
  platform           varchar(10) NOT NULL CHECK (platform IN ('android', 'ios')),
  fcm_token          text,
  app_version        varchar(20),
  refresh_token_hash text NOT NULL,                     -- ротация при каждом /auth/refresh
  expires_at         timestamptz NOT NULL,
  revoked_at         timestamptz,
  last_seen_at       timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, device_id)
);

-- ============================ ГАРАЖ ==================================
CREATE TABLE vehicle_categories (
  code        varchar(32) PRIMARY KEY,                  -- 'sedan','porter','excavator',...
  modules     service_module[] NOT NULL,                -- категория может работать в нескольких модулях
  name_ru     varchar(64) NOT NULL,
  name_ky     varchar(64) NOT NULL,
  icon        varchar(64),
  spec_schema jsonb NOT NULL DEFAULT '{}',              -- JSON Schema доп. полей → динамическая форма в app
  sort_order  smallint NOT NULL DEFAULT 0,
  is_active   boolean NOT NULL DEFAULT true
);

CREATE TABLE vehicles (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id            uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  category_code       varchar(32) NOT NULL REFERENCES vehicle_categories(code),
  make                varchar(48) NOT NULL,
  model               varchar(48) NOT NULL,
  year                smallint CHECK (year BETWEEN 1960 AND 2100),
  color               varchar(32),
  plate_number        varchar(16) NOT NULL,             -- нормализованный: '01KG123ABC'
  seats               smallint,                         -- межгород: пассажирских мест
  payload_kg          int,                              -- грузоподъёмность
  cargo_volume_m3     numeric(5,1),
  lift_capacity_t     numeric(5,1),                     -- кран / манипулятор
  boom_reach_m        numeric(5,1),                     -- вылет стрелы
  bucket_volume_m3    numeric(4,2),                     -- объём ковша
  specs               jsonb NOT NULL DEFAULT '{}',      -- остальное по spec_schema
  verification_status verification_status NOT NULL DEFAULT 'draft',
  rejection_reason    text,
  is_archived         boolean NOT NULL DEFAULT false,
  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now(),
  UNIQUE (id, owner_id)                                 -- цель составных FK «машина принадлежит этому водителю»
);
CREATE UNIQUE INDEX ux_vehicles_plate_active ON vehicles (plate_number) WHERE NOT is_archived;
CREATE INDEX ix_vehicles_owner    ON vehicles (owner_id);
CREATE INDEX ix_vehicles_category ON vehicles (category_code) WHERE verification_status = 'approved';

CREATE TABLE vehicle_photos (                            -- публичные фото (видят пассажиры)
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  vehicle_id uuid NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
  file_key   text NOT NULL,
  kind       varchar(10) NOT NULL DEFAULT 'other' CHECK (kind IN ('front', 'side', 'back', 'interior', 'other')),
  sort_order smallint NOT NULL DEFAULT 0
);
CREATE INDEX ix_vehicle_photos_vehicle ON vehicle_photos (vehicle_id, sort_order);

CREATE TABLE driver_profiles (                           -- 1:1 с users, создаётся при первом входе в роль «Водитель»
  user_id             uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  verification_status verification_status NOT NULL DEFAULT 'draft',
  license_number      varchar(32),
  license_categories  varchar(32),                      -- 'B,C,CE'
  license_expires_at  date,
  active_vehicle_id   uuid,                             -- текущая машина из гаража
  rating              numeric(3,2),
  rating_count        int NOT NULL DEFAULT 0,
  completed_count     int NOT NULL DEFAULT 0,
  verified_at         timestamptz,
  created_at          timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (active_vehicle_id, user_id) REFERENCES vehicles (id, owner_id)  -- нельзя выбрать чужую машину
);

CREATE TABLE verification_documents (                    -- приватный бакет, только presigned URL
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id          uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  vehicle_id       uuid REFERENCES vehicles(id) ON DELETE CASCADE,  -- NULL = документ водителя
  type             document_type NOT NULL,
  file_key         text NOT NULL,
  status           verification_status NOT NULL DEFAULT 'pending',
  rejection_reason text,
  reviewed_by      uuid REFERENCES admin_users(id),
  reviewed_at      timestamptz,
  created_at       timestamptz NOT NULL DEFAULT now(),
  CHECK ((type IN ('vehicle_reg_front', 'vehicle_reg_back')) = (vehicle_id IS NOT NULL))
);
CREATE INDEX ix_docs_moderation_queue ON verification_documents (created_at) WHERE status = 'pending';
CREATE INDEX ix_docs_user ON verification_documents (user_id);

-- ========================== ГЕО-СПРАВОЧНИК ===========================
CREATE TABLE regions (                                   -- области + г. Бишкек, г. Ош
  id      smallserial PRIMARY KEY,
  name_ru varchar(64) NOT NULL,
  name_ky varchar(64) NOT NULL
);

CREATE TABLE localities (                                -- города и сёла КР (seed из OSM + ручная правка)
  id          serial PRIMARY KEY,
  region_id   smallint NOT NULL REFERENCES regions(id),
  district    varchar(64),                              -- район
  kind        varchar(10) NOT NULL CHECK (kind IN ('city', 'town', 'village')),
  name_ru     varchar(80) NOT NULL,
  name_ky     varchar(80) NOT NULL,
  search_text text NOT NULL,                            -- lower + ң→н, ө→о, ү→у + латиница + алиасы
  location    geography(Point, 4326) NOT NULL,
  population  int,
  is_popular  boolean NOT NULL DEFAULT false
);
CREATE INDEX ix_localities_search ON localities USING gin (search_text gin_trgm_ops);
CREATE INDEX ix_localities_geo    ON localities USING gist (location);

-- ===================== МОДУЛЬ 1: МЕЖГОРОД ============================
CREATE TABLE trips (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  driver_id         uuid NOT NULL REFERENCES users(id),
  vehicle_id        uuid NOT NULL,
  origin_id         int NOT NULL REFERENCES localities(id),
  destination_id    int NOT NULL REFERENCES localities(id),
  departure_at      timestamptz NOT NULL,
  seats_total       smallint NOT NULL CHECK (seats_total BETWEEN 1 AND 20),
  seats_available   smallint NOT NULL,
  price_per_seat    bigint NOT NULL CHECK (price_per_seat > 0),
  accepts_parcels   boolean NOT NULL DEFAULT false,
  parcel_price_from bigint,
  pickup_point      geography(Point, 4326),
  pickup_address    varchar(255),
  comment           text,
  status            trip_status NOT NULL DEFAULT 'scheduled',
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (vehicle_id, driver_id) REFERENCES vehicles (id, owner_id),
  CHECK (seats_available BETWEEN 0 AND seats_total),
  CHECK (origin_id <> destination_id)
);
CREATE INDEX ix_trips_open   ON trips (departure_at) WHERE status = 'scheduled';
CREATE INDEX ix_trips_driver ON trips (driver_id, departure_at DESC);

CREATE TABLE trip_points (                               -- маршрут: seq 0 = откуда, max = куда, между — сёла по пути
  trip_id           uuid NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
  seq               smallint NOT NULL CHECK (seq >= 0),
  locality_id       int NOT NULL REFERENCES localities(id),
  eta               timestamptz,
  price_from_origin bigint,                             -- для подсадки на часть маршрута
  PRIMARY KEY (trip_id, seq)
);
CREATE INDEX ix_trip_points_locality ON trip_points (locality_id, trip_id);

CREATE TABLE bookings (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  trip_id      uuid NOT NULL REFERENCES trips(id),
  passenger_id uuid NOT NULL REFERENCES users(id),
  from_seq     smallint NOT NULL,
  to_seq       smallint NOT NULL,
  seats        smallint NOT NULL CHECK (seats BETWEEN 1 AND 8),
  price_total  bigint NOT NULL CHECK (price_total > 0),
  status       booking_status NOT NULL DEFAULT 'pending',
  comment      text,
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (trip_id, from_seq) REFERENCES trip_points (trip_id, seq),
  FOREIGN KEY (trip_id, to_seq)   REFERENCES trip_points (trip_id, seq),
  CHECK (from_seq < to_seq)
);
CREATE UNIQUE INDEX ux_booking_one_active ON bookings (trip_id, passenger_id) WHERE status IN ('pending', 'confirmed');
CREATE INDEX ix_bookings_passenger ON bookings (passenger_id, created_at DESC);

CREATE TABLE parcels (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  trip_id         uuid NOT NULL REFERENCES trips(id),
  sender_id       uuid NOT NULL REFERENCES users(id),
  from_seq        smallint NOT NULL,
  to_seq          smallint NOT NULL,
  description     varchar(255) NOT NULL,
  size            char(1) NOT NULL CHECK (size IN ('S', 'M', 'L')),
  weight_kg       numeric(5,1),
  photo_key       text,
  recipient_name  varchar(120) NOT NULL,
  recipient_phone varchar(16) NOT NULL,
  price           bigint NOT NULL CHECK (price > 0),
  delivery_code   varchar(6),                           -- получатель называет код водителю при вручении
  status          parcel_status NOT NULL DEFAULT 'requested',
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (trip_id, from_seq) REFERENCES trip_points (trip_id, seq),
  FOREIGN KEY (trip_id, to_seq)   REFERENCES trip_points (trip_id, seq),
  CHECK (from_seq < to_seq)
);
CREATE INDEX ix_parcels_trip   ON parcels (trip_id);
CREATE INDEX ix_parcels_sender ON parcels (sender_id, created_at DESC);

-- ============ МОДУЛЬ 2: ГРУЗОПЕРЕВОЗКИ (аукцион InDrive-style) =======
CREATE TABLE cargo_orders (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id       uuid NOT NULL REFERENCES users(id),
  category_code     varchar(32) NOT NULL REFERENCES vehicle_categories(code),
  pickup_point      geography(Point, 4326) NOT NULL,
  pickup_address    varchar(255) NOT NULL,
  dropoff_point     geography(Point, 4326) NOT NULL,
  dropoff_address   varchar(255) NOT NULL,
  distance_m        int,                                -- OSRM при создании
  scheduled_at      timestamptz,                        -- NULL = «сейчас»
  cargo_type        varchar(32) NOT NULL,               -- 'moving','construction','furniture','appliances','other'
  cargo_description text,
  weight_kg         int,
  loaders_needed    smallint NOT NULL DEFAULT 0 CHECK (loaders_needed BETWEEN 0 AND 10),
  offered_price     bigint NOT NULL CHECK (offered_price > 0),   -- цена заказчика
  final_price       bigint,
  driver_id         uuid REFERENCES users(id),
  vehicle_id        uuid REFERENCES vehicles(id),
  accepted_offer_id uuid,
  status            cargo_order_status NOT NULL DEFAULT 'searching',
  search_radius_m   int NOT NULL DEFAULT 3000,          -- расширяется джобой: 3 → 7 → 15 км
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

CREATE TABLE cargo_offers (                              -- «Принять за N» или своя цена водителя
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id    uuid NOT NULL REFERENCES cargo_orders(id),
  driver_id   uuid NOT NULL REFERENCES users(id),
  vehicle_id  uuid NOT NULL,
  price       bigint NOT NULL CHECK (price > 0),
  eta_minutes smallint,
  status      offer_status NOT NULL DEFAULT 'active',
  expires_at  timestamptz NOT NULL,                     -- оффер живёт ~60–90 с
  created_at  timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (vehicle_id, driver_id) REFERENCES vehicles (id, owner_id)
);
CREATE UNIQUE INDEX ux_offer_one_active ON cargo_offers (order_id, driver_id) WHERE status = 'active';
ALTER TABLE cargo_orders ADD CONSTRAINT fk_cargo_accepted_offer
  FOREIGN KEY (accepted_offer_id) REFERENCES cargo_offers(id);

CREATE TABLE cargo_dispatch_log (                        -- кому разослан заказ: анти-дубли пушей + аналитика
  order_id    uuid NOT NULL REFERENCES cargo_orders(id),
  driver_id   uuid NOT NULL REFERENCES users(id),
  distance_m  int NOT NULL,
  notified_at timestamptz NOT NULL DEFAULT now(),
  seen_at     timestamptz,
  PRIMARY KEY (order_id, driver_id)
);

-- ===== ПРИСУТСТВИЕ ВОДИТЕЛЯ (общая для грузов и спецтехники) =========
-- «Горячая» копия — Redis GEO (пишется каждые 5–10 с); сюда — раз в 30–60 с и при смене статуса.
CREATE TABLE driver_presence (
  driver_id  uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  vehicle_id uuid NOT NULL,
  status     presence_status NOT NULL DEFAULT 'offline',  -- Свободен / Занят / Офлайн
  location   geography(Point, 4326),
  heading    smallint,
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (vehicle_id, driver_id) REFERENCES vehicles (id, owner_id)
);
CREATE INDEX ix_presence_geo ON driver_presence USING gist (location) WHERE status <> 'offline';

-- ================= МОДУЛЬ 3: СПЕЦТЕХНИКА НА КАРТЕ ====================
CREATE TABLE equipment_listings (                        -- 1:1 с vehicle: карточка на карте
  vehicle_id            uuid PRIMARY KEY,
  owner_id              uuid NOT NULL REFERENCES users(id),
  base_location         geography(Point, 4326) NOT NULL, -- где стоит техника, когда водитель офлайн
  base_address          varchar(255),
  service_radius_km     smallint NOT NULL DEFAULT 30 CHECK (service_radius_km BETWEEN 1 AND 500), -- радиус подачи
  price_per_hour        bigint,
  price_per_shift       bigint,                         -- смена 8 ч
  min_hours             smallint NOT NULL DEFAULT 2,
  delivery_price_per_km bigint,                         -- подача трала/своим ходом
  with_operator         boolean NOT NULL DEFAULT true,
  description           text,
  is_published          boolean NOT NULL DEFAULT false,
  updated_at            timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (vehicle_id, owner_id) REFERENCES vehicles (id, owner_id) ON DELETE CASCADE,
  CHECK (price_per_hour IS NOT NULL OR price_per_shift IS NOT NULL)
);
CREATE INDEX ix_listings_geo ON equipment_listings USING gist (base_location) WHERE is_published;

CREATE TABLE equipment_requests (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id    uuid NOT NULL REFERENCES users(id),
  vehicle_id     uuid NOT NULL REFERENCES equipment_listings(vehicle_id),
  work_point     geography(Point, 4326) NOT NULL,
  work_address   varchar(255) NOT NULL,
  start_at       timestamptz NOT NULL,
  hours          smallint NOT NULL CHECK (hours > 0),
  comment        text,
  proposed_price bigint,
  agreed_price   bigint,
  status         equipment_req_status NOT NULL DEFAULT 'pending',
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_eq_req_vehicle  ON equipment_requests (vehicle_id, created_at DESC);
CREATE INDEX ix_eq_req_customer ON equipment_requests (customer_id, created_at DESC);

-- ======================= ОТЗЫВЫ / ЧАТ / УВЕДОМЛЕНИЯ ==================
CREATE TABLE reviews (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  module      service_module NOT NULL,
  entity_id   uuid NOT NULL,                            -- booking / parcel / cargo_order / equipment_request
  author_id   uuid NOT NULL REFERENCES users(id),
  target_id   uuid NOT NULL REFERENCES users(id),
  target_role user_role NOT NULL,
  rating      smallint NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment     text,
  created_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE (module, entity_id, author_id),
  CHECK (author_id <> target_id)
);
CREATE INDEX ix_reviews_target ON reviews (target_id, target_role, created_at DESC);

CREATE TABLE conversations (                             -- чат привязан к сделке, не к паре пользователей
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  module     service_module NOT NULL,
  entity_id  uuid NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  closed_at  timestamptz,                               -- read-only через 24 ч после завершения
  UNIQUE (module, entity_id)
);

CREATE TABLE conversation_members (
  conversation_id uuid NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  user_id         uuid NOT NULL REFERENCES users(id),
  last_read_id    bigint,
  PRIMARY KEY (conversation_id, user_id)
);
CREATE INDEX ix_conv_members_user ON conversation_members (user_id);

CREATE TABLE messages (
  id              bigserial PRIMARY KEY,
  conversation_id uuid NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  sender_id       uuid REFERENCES users(id),            -- NULL = системное
  kind            varchar(10) NOT NULL DEFAULT 'text' CHECK (kind IN ('text', 'image', 'location', 'system')),
  body            text,
  attachment_key  text,
  location        geography(Point, 4326),
  created_at      timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_messages_conv ON messages (conversation_id, id DESC);

CREATE TABLE notifications (                             -- лента in-app; push уходит через FCM
  id         bigserial PRIMARY KEY,
  user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type       varchar(48) NOT NULL,                      -- 'cargo.offer_received' = ключ i18n-шаблона
  payload    jsonb NOT NULL DEFAULT '{}',               -- параметры шаблона + deeplink
  read_at    timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_notifications_user ON notifications (user_id, id DESC);

-- ===================== БИЛЛИНГ: КОШЕЛЁК + LEDGER =====================
CREATE TABLE wallets (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      uuid UNIQUE REFERENCES users(id),        -- NULL у системных кошельков
  type         wallet_type NOT NULL DEFAULT 'user',
  currency     char(3) NOT NULL DEFAULT 'KGS',
  balance      bigint NOT NULL DEFAULT 0,               -- тыйыны; проекция ledger_entries
  credit_limit bigint NOT NULL DEFAULT 0 CHECK (credit_limit >= 0),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  CHECK ((type = 'user') = (user_id IS NOT NULL)),
  CHECK (type <> 'user' OR balance >= -credit_limit)
);

CREATE TABLE ledger_transactions (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  type             ledger_tx_type NOT NULL,
  idempotency_key  varchar(100) NOT NULL UNIQUE,        -- 'commission:cargo_order:<id>' — двойное списание невозможно
  module           service_module,
  reference_type   varchar(32),                         -- 'cargo_order','booking','payment','driver_shift'
  reference_id     uuid,
  description      varchar(255),
  created_by_admin uuid REFERENCES admin_users(id),     -- ручные корректировки
  created_at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_ledger_tx_ref ON ledger_transactions (reference_type, reference_id);

CREATE TABLE ledger_entries (                            -- append-only, двойная запись
  id             bigserial PRIMARY KEY,
  transaction_id uuid NOT NULL REFERENCES ledger_transactions(id),
  wallet_id      uuid NOT NULL REFERENCES wallets(id),
  amount         bigint NOT NULL CHECK (amount <> 0),   -- + приход / − расход
  balance_after  bigint NOT NULL,
  created_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_ledger_wallet ON ledger_entries (wallet_id, id DESC);

-- Гарантия: сумма проводок каждой транзакции = 0 (проверка на COMMIT)
CREATE FUNCTION ledger_check_balanced() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF (SELECT sum(amount) FROM ledger_entries WHERE transaction_id = NEW.transaction_id) <> 0 THEN
    RAISE EXCEPTION 'ledger transaction % is not balanced', NEW.transaction_id;
  END IF;
  RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER trg_ledger_balanced AFTER INSERT ON ledger_entries
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION ledger_check_balanced();

CREATE TABLE tariffs (                                   -- настраивается в админке по модулю/категории/региону
  id                  serial PRIMARY KEY,
  module              service_module NOT NULL,
  category_code       varchar(32) REFERENCES vehicle_categories(code), -- NULL = все категории модуля
  region_id           smallint REFERENCES regions(id),                 -- NULL = вся страна
  shift_price         bigint,                           -- NULL = смены не продаются
  shift_hours         smallint NOT NULL DEFAULT 24,
  commission_percent  numeric(5,2) CHECK (commission_percent BETWEEN 0 AND 100),
  commission_fixed    bigint,
  min_balance_to_work bigint NOT NULL DEFAULT 0,        -- без смены: баланс ≥ N, чтобы брать заказы
  is_active           boolean NOT NULL DEFAULT true,
  valid_from          timestamptz NOT NULL DEFAULT now(),
  valid_to            timestamptz,
  CHECK (shift_price IS NOT NULL OR commission_percent IS NOT NULL OR commission_fixed IS NOT NULL)
);

CREATE TABLE driver_shifts (                             -- купленная смена = безлимит заказов без комиссии
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  driver_id    uuid NOT NULL REFERENCES users(id),
  module       service_module NOT NULL,
  tariff_id    int NOT NULL REFERENCES tariffs(id),
  price        bigint NOT NULL,
  starts_at    timestamptz NOT NULL,                    -- покупка при активной смене → старт с её конца
  ends_at      timestamptz NOT NULL,
  ledger_tx_id uuid NOT NULL REFERENCES ledger_transactions(id),
  created_at   timestamptz NOT NULL DEFAULT now(),
  CHECK (ends_at > starts_at),
  EXCLUDE USING gist (driver_id WITH =, module WITH =, tstzrange(starts_at, ends_at) WITH &&)
);

CREATE TABLE payments (                                  -- пополнения через агрегатор (Freedom Pay / O!Касса / ...)
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id             uuid NOT NULL REFERENCES users(id),
  wallet_id           uuid NOT NULL REFERENCES wallets(id),
  provider            varchar(24) NOT NULL,             -- 'freedompay','okassa','mbank'
  method              varchar(16),                      -- 'card','qr','ewallet'
  amount              bigint NOT NULL CHECK (amount > 0),
  status              payment_status NOT NULL DEFAULT 'created',
  provider_payment_id varchar(100),
  payment_url         text,
  failure_reason      varchar(255),
  ledger_tx_id        uuid REFERENCES ledger_transactions(id),
  created_at          timestamptz NOT NULL DEFAULT now(),
  paid_at             timestamptz,
  UNIQUE (provider, provider_payment_id)
);
CREATE INDEX ix_payments_user    ON payments (user_id, created_at DESC);
CREATE INDEX ix_payments_pending ON payments (created_at) WHERE status IN ('created', 'pending');

CREATE TABLE payment_events (                            -- сырой лог колбэков: разбор споров с агрегатором
  id           bigserial PRIMARY KEY,
  payment_id   uuid REFERENCES payments(id),
  provider     varchar(24) NOT NULL,
  payload      jsonb NOT NULL,
  signature_ok boolean NOT NULL,
  received_at  timestamptz NOT NULL DEFAULT now()
);

-- ============================ SEED ===================================
INSERT INTO vehicle_categories (code, modules, name_ru, name_ky, sort_order) VALUES
  ('sedan',       '{intercity}',        'Легковой автомобиль',      'Жеңил унаа',                10),
  ('minivan',     '{intercity}',        'Минивэн',                  'Минивэн',                   20),
  ('microbus',    '{intercity}',        'Микроавтобус',             'Микроавтобус',              30),
  ('porter',      '{cargo}',            'Портер (до 1,5 т)',        'Портер (1,5 т чейин)',      40),
  ('sprinter',    '{cargo}',            'Спринтер / Газель (до 3,5 т)', 'Спринтер / Газель (3,5 т чейин)', 50),
  ('truck_10t',   '{cargo}',            'Грузовик (до 10 т)',       'Жүк ташуучу унаа (10 т чейин)', 60),
  ('fura',        '{cargo}',            'Фура (20+ т)',             'Фура (20+ т)',              70),
  ('dump_truck',  '{cargo,special}',    'Самосвал',                 'Самосвал',                  80),
  ('excavator',   '{special}',          'Экскаватор',               'Экскаватор',                90),
  ('backhoe',     '{special}',          'Экскаватор-погрузчик',     'Экскаватор-жүктөгүч',      100),
  ('manipulator', '{special}',          'Манипулятор',              'Манипулятор',              110),
  ('crane',       '{special}',          'Автокран',                 'Автокран',                 120),
  ('tow_truck',   '{special}',          'Эвакуатор',                'Эвакуатор',                130);

INSERT INTO wallets (type) VALUES ('platform_revenue'), ('gateway_clearing');
