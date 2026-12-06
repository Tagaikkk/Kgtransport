-- 0001 — ядро: пользователи, сессии, гараж, верификация, админы.
-- Деньги — BIGINT в тыйынах, время — timestamptz (UTC), координаты — geography(Point,4326).
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE TYPE user_role           AS ENUM ('client', 'driver');
CREATE TYPE app_locale          AS ENUM ('ru', 'ky');
CREATE TYPE service_module      AS ENUM ('intercity', 'cargo', 'special');
CREATE TYPE verification_status AS ENUM ('draft', 'pending', 'approved', 'rejected');
CREATE TYPE document_type       AS ENUM ('driver_license_front', 'driver_license_back',
                                         'vehicle_reg_front', 'vehicle_reg_back',
                                         'selfie_with_license', 'operator_license');

-- updated_at выставляет БД, а не приложение: забыть невозможно
CREATE FUNCTION set_updated_at() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END $$;

-- ------------------------------ ADMIN --------------------------------
CREATE TABLE admin_users (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email         varchar(120) NOT NULL UNIQUE,
  password_hash text NOT NULL,
  totp_secret   text,
  role          varchar(16) NOT NULL CHECK (role IN ('superadmin', 'moderator', 'support', 'finance')),
  is_active     boolean NOT NULL DEFAULT true,
  created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE admin_audit_log (
  id          bigserial PRIMARY KEY,
  admin_id    uuid NOT NULL REFERENCES admin_users(id),
  action      varchar(64) NOT NULL,
  entity_type varchar(32) NOT NULL,
  entity_id   uuid,
  payload     jsonb,
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_audit_entity ON admin_audit_log (entity_type, entity_id);

-- ------------------------------ USERS --------------------------------
CREATE TABLE users (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  phone               varchar(13) NOT NULL UNIQUE CHECK (phone ~ '^\+996[0-9]{9}$'),
  full_name           varchar(120),
  avatar_key          text,
  locale              app_locale NOT NULL DEFAULT 'ru',
  active_role         user_role  NOT NULL DEFAULT 'client',
  client_rating       numeric(3,2),
  client_rating_count int NOT NULL DEFAULT 0,
  is_blocked          boolean NOT NULL DEFAULT false,
  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now(),
  deleted_at          timestamptz
);
CREATE TRIGGER trg_users_updated_at BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE user_devices (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id            uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  device_id          varchar(64) NOT NULL,
  platform           varchar(10) NOT NULL CHECK (platform IN ('android', 'ios')),
  fcm_token          text,
  app_version        varchar(20),
  refresh_token_hash text NOT NULL,
  expires_at         timestamptz NOT NULL,
  revoked_at         timestamptz,
  last_seen_at       timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, device_id)
);

-- ------------------------------ GARAGE -------------------------------
CREATE TABLE vehicle_categories (
  code        varchar(32) PRIMARY KEY,
  modules     service_module[] NOT NULL CHECK (cardinality(modules) > 0),
  name_ru     varchar(64) NOT NULL,
  name_ky     varchar(64) NOT NULL,
  icon        varchar(64),
  spec_schema jsonb NOT NULL DEFAULT '{}',   -- {"required": ["seats", ...]} → валидация и форма в приложении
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
  plate_number        varchar(16) NOT NULL,
  seats               smallint CHECK (seats BETWEEN 1 AND 60),
  payload_kg          int CHECK (payload_kg > 0),
  cargo_volume_m3     numeric(5,1) CHECK (cargo_volume_m3 > 0),
  lift_capacity_t     numeric(5,1) CHECK (lift_capacity_t > 0),
  boom_reach_m        numeric(5,1) CHECK (boom_reach_m > 0),
  bucket_volume_m3    numeric(4,2) CHECK (bucket_volume_m3 > 0),
  specs               jsonb NOT NULL DEFAULT '{}',
  verification_status verification_status NOT NULL DEFAULT 'draft',
  rejection_reason    text,
  submitted_at        timestamptz,
  is_archived         boolean NOT NULL DEFAULT false,
  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now(),
  UNIQUE (id, owner_id)
);
CREATE UNIQUE INDEX ux_vehicles_plate_active ON vehicles (plate_number) WHERE NOT is_archived;
CREATE INDEX ix_vehicles_owner    ON vehicles (owner_id);
CREATE INDEX ix_vehicles_category ON vehicles (category_code) WHERE verification_status = 'approved';
CREATE INDEX ix_vehicles_moderation ON vehicles (submitted_at) WHERE verification_status = 'pending';
CREATE TRIGGER trg_vehicles_updated_at BEFORE UPDATE ON vehicles FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE vehicle_photos (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  vehicle_id uuid NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
  file_key   text NOT NULL,
  kind       varchar(10) NOT NULL DEFAULT 'other' CHECK (kind IN ('front', 'side', 'back', 'interior', 'other')),
  sort_order smallint NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_vehicle_photos_vehicle ON vehicle_photos (vehicle_id, sort_order);

CREATE TABLE driver_profiles (
  user_id             uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  verification_status verification_status NOT NULL DEFAULT 'draft',
  rejection_reason    text,
  license_number      varchar(32),
  license_categories  varchar(32),
  license_expires_at  date,
  active_vehicle_id   uuid,
  rating              numeric(3,2),
  rating_count        int NOT NULL DEFAULT 0,
  completed_count     int NOT NULL DEFAULT 0,
  submitted_at        timestamptz,
  verified_at         timestamptz,
  created_at          timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (active_vehicle_id, user_id) REFERENCES vehicles (id, owner_id)
);
CREATE INDEX ix_drivers_moderation ON driver_profiles (submitted_at) WHERE verification_status = 'pending';

CREATE TABLE verification_documents (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id          uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  vehicle_id       uuid REFERENCES vehicles(id) ON DELETE CASCADE,
  type             document_type NOT NULL,
  file_key         text NOT NULL,
  status           verification_status NOT NULL DEFAULT 'pending',
  rejection_reason text,
  reviewed_by      uuid REFERENCES admin_users(id),
  reviewed_at      timestamptz,
  created_at       timestamptz NOT NULL DEFAULT now(),
  CHECK ((type IN ('vehicle_reg_front', 'vehicle_reg_back')) = (vehicle_id IS NOT NULL))
);
CREATE INDEX ix_docs_user    ON verification_documents (user_id, type, created_at DESC);
CREATE INDEX ix_docs_vehicle ON verification_documents (vehicle_id, type, created_at DESC) WHERE vehicle_id IS NOT NULL;
