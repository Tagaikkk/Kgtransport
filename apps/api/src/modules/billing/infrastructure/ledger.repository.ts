import { Inject, Injectable } from '@nestjs/common';
import { sql } from 'drizzle-orm';
import { DB, Db, DbOrTx } from '../../../infrastructure/db/db.module';
import type { ServiceModule } from '../../../infrastructure/db/schema';
import { LedgerTxType, Tariff, WalletState } from '../domain/billing';

export interface Posting {
  type: LedgerTxType;
  /** Уникален навсегда: повторная проводка с тем же ключом — no-op */
  key: string;
  module?: ServiceModule | null;
  refType?: string | null;
  refId?: string | null;
  description?: string | null;
  adminId?: string | null;
  entries: { walletId: string; amount: number }[];
}

export interface LedgerLine {
  id: number;
  amount: number;
  balanceAfter: number;
  type: LedgerTxType;
  module: ServiceModule | null;
  refType: string | null;
  refId: string | null;
  description: string | null;
  createdAt: Date;
}

type TariffRow = {
  id: number; module: ServiceModule; category_code: string | null; shift_price: string | null; shift_hours: number;
  commission_percent: string; commission_fixed: string; min_balance_to_work: string; is_active: boolean;
}

export const toTariff = (r: TariffRow): Tariff => ({
  id: r.id,
  module: r.module,
  categoryCode: r.category_code,
  shiftPrice: r.shift_price === null ? null : Number(r.shift_price),
  shiftHours: r.shift_hours,
  commissionPercent: Number(r.commission_percent),
  commissionFixed: Number(r.commission_fixed),
  minBalanceToWork: Number(r.min_balance_to_work),
  isActive: r.is_active,
});

/** Кошельки и проводки. Баланс меняется только здесь, в одной транзакции с записью проводки. */
@Injectable()
export class LedgerRepository {
  private readonly systemWallets = new Map<string, string>();

  constructor(@Inject(DB) private readonly db: Db) {}

  async systemWalletId(type: 'platform_revenue' | 'gateway_clearing'): Promise<string> {
    const cached = this.systemWallets.get(type);
    if (cached) return cached;
    const res = await this.db.execute<{ id: string }>(sql`SELECT id FROM wallets WHERE type = ${type}`);
    if (!res.rows[0]) throw new Error(`system wallet ${type} is missing`);
    this.systemWallets.set(type, res.rows[0].id);
    return res.rows[0].id;
  }

  /** Кошелёк пользователя создаётся при первом обращении. lock — SELECT FOR UPDATE (внутри транзакции). */
  async userWallet(tx: DbOrTx, userId: string, lock = false): Promise<WalletState> {
    await tx.execute(sql`INSERT INTO wallets (user_id) VALUES (${userId}) ON CONFLICT (user_id) DO NOTHING`);
    const res = await tx.execute<{ id: string; balance: string; credit_limit: string }>(
      sql`SELECT id, balance, credit_limit FROM wallets WHERE user_id = ${userId} ${lock ? sql`FOR UPDATE` : sql``}`,
    );
    const w = res.rows[0];
    return { id: w.id, balance: Number(w.balance), creditLimit: Number(w.credit_limit) };
  }

  /**
   * Двойная запись: сумма entries = 0 (иначе COMMIT упадёт на триггере).
   * Возвращает id транзакции или null, если проводка с этим ключом уже была.
   */
  async post(tx: DbOrTx, p: Posting): Promise<string | null> {
    const ins = await tx.execute<{ id: string }>(sql`
      INSERT INTO ledger_transactions (type, idempotency_key, module, reference_type, reference_id, description, created_by_admin)
      VALUES (${p.type}, ${p.key}, ${p.module ?? null}, ${p.refType ?? null}, ${p.refId ?? null}, ${p.description ?? null}, ${p.adminId ?? null})
      ON CONFLICT (idempotency_key) DO NOTHING
      RETURNING id`);
    const txId = ins.rows[0]?.id;
    if (!txId) return null;
    // фиксированный порядок блокировок кошельков — без дедлоков
    for (const e of [...p.entries].sort((a, b) => a.walletId.localeCompare(b.walletId))) {
      const upd = await tx.execute<{ balance: string }>(
        sql`UPDATE wallets SET balance = balance + ${e.amount}, updated_at = now() WHERE id = ${e.walletId} RETURNING balance`,
      );
      await tx.execute(sql`
        INSERT INTO ledger_entries (transaction_id, wallet_id, amount, balance_after)
        VALUES (${txId}, ${e.walletId}, ${e.amount}, ${upd.rows[0].balance})`);
    }
    return txId;
  }

  /** Проводка по ключу: для возврата комиссии на ту же сумму. */
  async findPosting(tx: DbOrTx, key: string): Promise<{ id: string; entries: { walletId: string; amount: number }[] } | null> {
    const res = await tx.execute<{ id: string; wallet_id: string; amount: string }>(sql`
      SELECT t.id, e.wallet_id, e.amount FROM ledger_transactions t JOIN ledger_entries e ON e.transaction_id = t.id
       WHERE t.idempotency_key = ${key}`);
    if (!res.rows.length) return null;
    return { id: res.rows[0].id, entries: res.rows.map((r) => ({ walletId: r.wallet_id, amount: Number(r.amount) })) };
  }

  async lines(walletId: string, beforeId: number | null, limit: number): Promise<LedgerLine[]> {
    const res = await this.db.execute<{
      id: string; amount: string; balance_after: string; type: LedgerTxType; module: ServiceModule | null;
      reference_type: string | null; reference_id: string | null; description: string | null; created_at: Date;
    }>(sql`
      SELECT e.id, e.amount, e.balance_after, t.type, t.module, t.reference_type, t.reference_id, t.description, e.created_at
        FROM ledger_entries e JOIN ledger_transactions t ON t.id = e.transaction_id
       WHERE e.wallet_id = ${walletId} ${beforeId ? sql`AND e.id < ${beforeId}` : sql``}
       ORDER BY e.id DESC LIMIT ${limit}`);
    return res.rows.map((r) => ({
      id: Number(r.id), amount: Number(r.amount), balanceAfter: Number(r.balance_after), type: r.type, module: r.module,
      refType: r.reference_type, refId: r.reference_id, description: r.description, createdAt: new Date(r.created_at),
    }));
  }

  /** Тариф: сначала для категории, потом общий для модуля. */
  async tariff(tx: DbOrTx, module: ServiceModule, categoryCode: string | null): Promise<Tariff | null> {
    const res = await tx.execute<TariffRow>(sql`
      SELECT * FROM tariffs
       WHERE is_active AND module = ${module} AND (category_code IS NULL OR category_code = ${categoryCode})
       ORDER BY category_code NULLS LAST LIMIT 1`);
    return res.rows[0] ? toTariff(res.rows[0]) : null;
  }

  async tariffs(): Promise<Tariff[]> {
    const res = await this.db.execute<TariffRow>(sql`SELECT * FROM tariffs ORDER BY module, category_code NULLS FIRST, id`);
    return res.rows.map(toTariff);
  }

  /** До какого момента у водителя оплачены смены по модулю (непрерывно от «сейчас»); null — смены нет. */
  async shiftCoveredUntil(tx: DbOrTx, driverId: string, module: ServiceModule): Promise<Date | null> {
    const res = await tx.execute<{ until: Date | null }>(sql`
      SELECT max(ends_at) AS until FROM driver_shifts
       WHERE driver_id = ${driverId} AND module = ${module} AND ends_at > now()`);
    return res.rows[0]?.until ? new Date(res.rows[0].until) : null;
  }

  async hasActiveShift(tx: DbOrTx, driverId: string, module: ServiceModule): Promise<boolean> {
    const res = await tx.execute(sql`
      SELECT 1 FROM driver_shifts WHERE driver_id = ${driverId} AND module = ${module} AND starts_at <= now() AND ends_at > now()`);
    return res.rows.length > 0;
  }

  async activeShifts(driverId: string): Promise<{ module: ServiceModule; startsAt: Date; endsAt: Date }[]> {
    const res = await this.db.execute<{ module: ServiceModule; starts_at: Date; ends_at: Date }>(sql`
      SELECT module, min(starts_at) AS starts_at, max(ends_at) AS ends_at FROM driver_shifts
       WHERE driver_id = ${driverId} AND ends_at > now() GROUP BY module ORDER BY module`);
    return res.rows.map((r) => ({ module: r.module, startsAt: new Date(r.starts_at), endsAt: new Date(r.ends_at) }));
  }
}
