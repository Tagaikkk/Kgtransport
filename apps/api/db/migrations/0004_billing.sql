-- 0004 — биллинг: кошелёк в KGS (тыйыны), двойная запись, тарифы, смены водителя, пополнения через агрегатор.
-- Баланс кошелька — проекция ledger_entries; меняется только через проводки (BillingService.post).

CREATE TYPE wallet_type    AS ENUM ('user', 'platform_revenue', 'gateway_clearing');
CREATE TYPE ledger_tx_type AS ENUM ('topup', 'shift_purchase', 'commission', 'commission_refund', 'bonus', 'adjustment');
CREATE TYPE payment_status AS ENUM ('created', 'pending', 'succeeded', 'failed', 'cancelled', 'refunded');

CREATE TABLE wallets (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      uuid UNIQUE REFERENCES users(id),
  type         wallet_type NOT NULL DEFAULT 'user',
  currency     char(3) NOT NULL DEFAULT 'KGS',
  balance      bigint NOT NULL DEFAULT 0,
  credit_limit bigint NOT NULL DEFAULT 0 CHECK (credit_limit >= 0),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  CHECK ((type = 'user') = (user_id IS NOT NULL)),
  CHECK (type <> 'user' OR balance >= -credit_limit)
);
CREATE UNIQUE INDEX ux_wallets_system ON wallets (type) WHERE type <> 'user';

CREATE TABLE ledger_transactions (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  type             ledger_tx_type NOT NULL,
  idempotency_key  varchar(100) NOT NULL UNIQUE,
  module           service_module,
  reference_type   varchar(32),
  reference_id     uuid,
  description      varchar(255),
  created_by_admin uuid REFERENCES admin_users(id),
  created_at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_ledger_tx_ref ON ledger_transactions (reference_type, reference_id);

CREATE TABLE ledger_entries (
  id             bigserial PRIMARY KEY,
  transaction_id uuid NOT NULL REFERENCES ledger_transactions(id),
  wallet_id      uuid NOT NULL REFERENCES wallets(id),
  amount         bigint NOT NULL CHECK (amount <> 0),
  balance_after  bigint NOT NULL,
  created_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_ledger_wallet ON ledger_entries (wallet_id, id DESC);
CREATE INDEX ix_ledger_entries_tx ON ledger_entries (transaction_id);

-- Сумма проводок каждой транзакции = 0; проверяется на COMMIT.
CREATE FUNCTION ledger_check_balanced() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF (SELECT sum(amount) FROM ledger_entries WHERE transaction_id = NEW.transaction_id) <> 0 THEN
    RAISE EXCEPTION 'ledger transaction % is not balanced', NEW.transaction_id;
  END IF;
  RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER trg_ledger_balanced AFTER INSERT ON ledger_entries
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION ledger_check_balanced();

-- Проводки неизменяемы.
CREATE FUNCTION ledger_append_only() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'ledger_entries is append-only';
END $$;
CREATE TRIGGER trg_ledger_append_only BEFORE UPDATE OR DELETE ON ledger_entries
  FOR EACH ROW EXECUTE FUNCTION ledger_append_only();

CREATE TABLE tariffs (
  id                  serial PRIMARY KEY,
  module              service_module NOT NULL,
  category_code       varchar(32) REFERENCES vehicle_categories(code),   -- NULL = все категории модуля
  shift_price         bigint CHECK (shift_price > 0),                     -- NULL = смены не продаются
  shift_hours         smallint NOT NULL DEFAULT 24 CHECK (shift_hours BETWEEN 1 AND 720),
  commission_percent  numeric(5,2) NOT NULL DEFAULT 0 CHECK (commission_percent BETWEEN 0 AND 100),
  commission_fixed    bigint NOT NULL DEFAULT 0 CHECK (commission_fixed >= 0),
  min_balance_to_work bigint NOT NULL DEFAULT 0 CHECK (min_balance_to_work >= 0),
  is_active           boolean NOT NULL DEFAULT true,
  updated_at          timestamptz NOT NULL DEFAULT now(),
  CHECK (shift_price IS NOT NULL OR commission_percent > 0 OR commission_fixed > 0)
);
CREATE UNIQUE INDEX ux_tariffs_scope ON tariffs (module, coalesce(category_code, '')) WHERE is_active;
CREATE TRIGGER trg_tariffs_updated_at BEFORE UPDATE ON tariffs FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE driver_shifts (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  driver_id    uuid NOT NULL REFERENCES users(id),
  module       service_module NOT NULL,
  tariff_id    int NOT NULL REFERENCES tariffs(id),
  price        bigint NOT NULL,
  starts_at    timestamptz NOT NULL,
  ends_at      timestamptz NOT NULL,
  ledger_tx_id uuid NOT NULL REFERENCES ledger_transactions(id),
  created_at   timestamptz NOT NULL DEFAULT now(),
  CHECK (ends_at > starts_at),
  EXCLUDE USING gist (driver_id WITH =, module WITH =, tstzrange(starts_at, ends_at) WITH &&)
);
CREATE INDEX ix_shifts_driver ON driver_shifts (driver_id, module, ends_at DESC);

CREATE TABLE payments (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id             uuid NOT NULL REFERENCES users(id),
  wallet_id           uuid NOT NULL REFERENCES wallets(id),
  provider            varchar(24) NOT NULL,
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

CREATE TABLE payment_events (
  id           bigserial PRIMARY KEY,
  payment_id   uuid REFERENCES payments(id),
  provider     varchar(24) NOT NULL,
  payload      jsonb NOT NULL,
  signature_ok boolean NOT NULL,
  received_at  timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE notifications (
  id         bigserial PRIMARY KEY,
  user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type       varchar(48) NOT NULL,              -- ключ шаблона: 'intercity.booking_requested'
  payload    jsonb NOT NULL DEFAULT '{}',
  read_at    timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_notifications_user ON notifications (user_id, id DESC);

INSERT INTO wallets (type) VALUES ('platform_revenue'), ('gateway_clearing');

-- Стартовые тарифы — заглушки, меняются в админке (раздел «Тарифы»).
INSERT INTO tariffs (module, shift_price, shift_hours, commission_percent, commission_fixed, min_balance_to_work) VALUES
  ('intercity', 20000, 24,  5, 0,     10000),   -- смена 200 сом / 24 ч  или 5% с подтверждённой брони
  ('cargo',     30000, 24, 10, 0,     20000),   -- смена 300 сом / 24 ч  или 10% с заказа
  ('special',   50000, 24,  0, 20000, 20000);   -- смена 500 сом / 24 ч  или 200 сом с принятой заявки
