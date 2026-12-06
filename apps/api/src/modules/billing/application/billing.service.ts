import { Inject, Injectable } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { sql } from 'drizzle-orm';
import { DB, Db, DbOrTx, DbTx } from '../../../infrastructure/db/db.module';
import type { ServiceModule } from '../../../infrastructure/db/schema';
import { formatSom } from '../../../shared/domain/money';
import { AppError } from '../../../shared/errors/app-error';
import { canDebit, chargesCommission, commissionFor, nextShiftWindow, Tariff, workAccess, WorkAccess } from '../domain/billing';
import { LedgerRepository } from '../infrastructure/ledger.repository';

export interface CommissionInput {
  driverId: string;
  module: ServiceModule;
  categoryCode: string | null;
  /** 'booking' | 'cargo_offer' | 'equipment_request' — ключ идемпотентности комиссии */
  refType: string;
  refId: string;
  price: number;
  description: string;
}

export interface ModuleAccess { module: ServiceModule; tariff: Tariff | null; access: WorkAccess }

const MODULES: ServiceModule[] = ['intercity', 'cargo', 'special'];

/**
 * Биллинг водителя: смена (безлимит заказов без комиссии) или комиссия с каждой сделки из кошелька.
 * Методы с tx вызываются модулями сделок внутри их транзакций — списание атомарно со сменой статуса.
 */
@Injectable()
export class BillingService {
  constructor(
    @Inject(DB) private readonly db: Db,
    private readonly ledger: LedgerRepository,
  ) {}

  async access(driverId: string, module: ServiceModule, categoryCode: string | null = null, tx: DbOrTx = this.db): Promise<ModuleAccess> {
    const tariff = await this.ledger.tariff(tx, module, categoryCode);
    // нет тарифа — модуль бесплатный
    if (!tariff) return { module, tariff: null, access: { allowed: true, via: 'balance' } };
    const [shift, wallet] = await Promise.all([this.ledger.hasActiveShift(tx, driverId, module), this.ledger.userWallet(tx, driverId)]);
    return { module, tariff, access: workAccess(tariff, shift, wallet.balance) };
  }

  /** Перед публикацией поездки / откликом на заказ. */
  async ensureCanWork(driverId: string, module: ServiceModule, categoryCode: string | null = null, tx: DbOrTx = this.db): Promise<void> {
    const { tariff, access } = await this.access(driverId, module, categoryCode, tx);
    if (access.allowed) return;
    if (access.reason === 'BALANCE_TOO_LOW') throw new AppError('BALANCE_TOO_LOW', 402, { params: { min: formatSom(tariff!.minBalanceToWork) } });
    throw new AppError('SHIFT_REQUIRED', 402);
  }

  /**
   * Перед откликом с конкретной ценой: допуск к работе и хватит ли баланса на комиссию,
   * чтобы заказчик не выбрал водителя, который потом не сможет принять заказ.
   */
  async ensureCanTakeDeal(driverId: string, module: ServiceModule, categoryCode: string | null, price: number): Promise<void> {
    await this.ensureCanWork(driverId, module, categoryCode);
    const tariff = await this.ledger.tariff(this.db, module, categoryCode);
    if (!tariff || !chargesCommission(tariff) || (await this.ledger.hasActiveShift(this.db, driverId, module))) return;
    const amount = commissionFor(tariff, price);
    const wallet = await this.ledger.userWallet(this.db, driverId);
    if (!canDebit(wallet, amount)) {
      throw new AppError('INSUFFICIENT_BALANCE', 402, { params: { required: formatSom(amount), balance: formatSom(wallet.balance) } });
    }
  }

  /**
   * Комиссия за сделку. Во время смены — 0. Повторный вызов для той же сделки ничего не списывает.
   * Возвращает списанную сумму.
   */
  async chargeCommission(tx: DbTx, c: CommissionInput): Promise<number> {
    const tariff = await this.ledger.tariff(tx, c.module, c.categoryCode);
    if (!tariff || !chargesCommission(tariff)) return 0;
    if (await this.ledger.hasActiveShift(tx, c.driverId, c.module)) return 0;
    const amount = commissionFor(tariff, c.price);
    if (amount <= 0) return 0;

    const wallet = await this.ledger.userWallet(tx, c.driverId, true);
    if (!canDebit(wallet, amount)) {
      throw new AppError('INSUFFICIENT_BALANCE', 402, { params: { required: formatSom(amount), balance: formatSom(wallet.balance) } });
    }
    const revenue = await this.ledger.systemWalletId('platform_revenue');
    const posted = await this.ledger.post(tx, {
      type: 'commission',
      key: `commission:${c.refType}:${c.refId}`,
      module: c.module,
      refType: c.refType,
      refId: c.refId,
      description: c.description,
      entries: [{ walletId: wallet.id, amount: -amount }, { walletId: revenue, amount }],
    });
    return posted ? amount : 0;
  }

  /** Возврат комиссии (сделку отменила другая сторона). Идемпотентно; нет комиссии — нечего возвращать. */
  async refundCommission(tx: DbTx, refType: string, refId: string, description: string): Promise<number> {
    const original = await this.ledger.findPosting(tx, `commission:${refType}:${refId}`);
    if (!original) return 0;
    const posted = await this.ledger.post(tx, {
      type: 'commission_refund',
      key: `commission_refund:${refType}:${refId}`,
      refType,
      refId,
      description,
      entries: original.entries.map((e) => ({ walletId: e.walletId, amount: -e.amount })),
    });
    return posted ? Math.max(...original.entries.map((e) => e.amount)) : 0;
  }

  /** Покупка смены с баланса. Новая смена стартует сразу или с конца уже оплаченной. */
  async buyShift(driverId: string, module: ServiceModule, idempotencyKey?: string) {
    return this.db.transaction(async (tx) => {
      const tariff = await this.ledger.tariff(tx, module, null);
      if (!tariff?.shiftPrice) throw new AppError('SHIFT_NOT_AVAILABLE', 422);
      const wallet = await this.ledger.userWallet(tx, driverId, true);
      // смена — только из собственных средств, без кредитного лимита
      if (wallet.balance < tariff.shiftPrice) {
        throw new AppError('INSUFFICIENT_BALANCE', 402, { params: { required: formatSom(tariff.shiftPrice), balance: formatSom(wallet.balance) } });
      }
      const key = `shift:${driverId}:${idempotencyKey ?? randomUUID()}`;
      const existing = await tx.execute<{ id: string; module: ServiceModule; starts_at: Date; ends_at: Date; price: string }>(sql`
        SELECT s.id, s.module, s.starts_at, s.ends_at, s.price FROM driver_shifts s
          JOIN ledger_transactions t ON t.id = s.ledger_tx_id WHERE t.idempotency_key = ${key}`);
      if (existing.rows[0]) return this.presentShift(existing.rows[0]);

      const window = nextShiftWindow(new Date(), await this.ledger.shiftCoveredUntil(tx, driverId, module), tariff.shiftHours);
      const revenue = await this.ledger.systemWalletId('platform_revenue');
      const txId = await this.ledger.post(tx, {
        type: 'shift_purchase',
        key,
        module,
        refType: 'driver_shift',
        description: `Смена ${tariff.shiftHours} ч`,
        entries: [{ walletId: wallet.id, amount: -tariff.shiftPrice }, { walletId: revenue, amount: tariff.shiftPrice }],
      });
      const res = await tx.execute<{ id: string; module: ServiceModule; starts_at: Date; ends_at: Date; price: string }>(sql`
        INSERT INTO driver_shifts (driver_id, module, tariff_id, price, starts_at, ends_at, ledger_tx_id)
        VALUES (${driverId}, ${module}, ${tariff.id}, ${tariff.shiftPrice}, ${window.startsAt.toISOString()}, ${window.endsAt.toISOString()}, ${txId})
        RETURNING id, module, starts_at, ends_at, price`);
      await tx.execute(sql`UPDATE ledger_transactions SET reference_id = ${res.rows[0].id} WHERE id = ${txId}`);
      return this.presentShift(res.rows[0]);
    });
  }

  private presentShift(r: { id: string; module: ServiceModule; starts_at: Date; ends_at: Date; price: string }) {
    return { id: r.id, module: r.module, startsAt: new Date(r.starts_at), endsAt: new Date(r.ends_at), price: Number(r.price) };
  }

  async wallet(userId: string) {
    const wallet = await this.ledger.userWallet(this.db, userId);
    const [shifts, modules] = await Promise.all([
      this.ledger.activeShifts(userId),
      Promise.all(MODULES.map((m) => this.access(userId, m))),
    ]);
    return { wallet, shifts, modules };
  }

  async history(userId: string, beforeId: number | null, limit: number) {
    const wallet = await this.ledger.userWallet(this.db, userId);
    return this.ledger.lines(wallet.id, beforeId, limit);
  }

  tariffs(): Promise<Tariff[]> {
    return this.ledger.tariffs();
  }

  // ------------------------------- админка -------------------------------

  async updateTariff(adminId: string, id: number, patch: Partial<Pick<Tariff, 'shiftPrice' | 'shiftHours' | 'commissionPercent' | 'commissionFixed' | 'minBalanceToWork' | 'isActive'>>) {
    return this.db.transaction(async (tx) => {
      const sets = [
        patch.shiftPrice !== undefined && sql`shift_price = ${patch.shiftPrice}`,
        patch.shiftHours !== undefined && sql`shift_hours = ${patch.shiftHours}`,
        patch.commissionPercent !== undefined && sql`commission_percent = ${patch.commissionPercent}`,
        patch.commissionFixed !== undefined && sql`commission_fixed = ${patch.commissionFixed}`,
        patch.minBalanceToWork !== undefined && sql`min_balance_to_work = ${patch.minBalanceToWork}`,
        patch.isActive !== undefined && sql`is_active = ${patch.isActive}`,
      ].filter((x) => x !== false);
      if (!sets.length) throw new AppError('VALIDATION_FAILED', 400);
      const res = await tx.execute(sql`UPDATE tariffs SET ${sql.join(sets, sql`, `)} WHERE id = ${id} RETURNING id`).catch((e: unknown) => {
        // CHECK: у тарифа должна остаться хотя бы смена или комиссия
        if ((e as { cause?: { code?: string } }).cause?.code === '23514') throw new AppError('VALIDATION_FAILED', 400);
        throw e;
      });
      if (!res.rows.length) throw new AppError('NOT_FOUND', 404);
      await tx.execute(sql`
        INSERT INTO admin_audit_log (admin_id, action, entity_type, payload)
        VALUES (${adminId}, 'tariff.update', 'tariff', ${JSON.stringify({ id, ...patch })}::jsonb)`);
    });
  }

  /** Ручная корректировка баланса (компенсация, бонус, штраф). Деньги берутся из/возвращаются в выручку платформы. */
  async adjust(adminId: string, userId: string, amount: number, reason: string) {
    return this.db.transaction(async (tx) => {
      const exists = await tx.execute(sql`SELECT 1 FROM users WHERE id = ${userId}`);
      if (!exists.rows.length) throw new AppError('NOT_FOUND', 404);
      const wallet = await this.ledger.userWallet(tx, userId, true);
      if (amount < 0 && !canDebit(wallet, -amount)) {
        throw new AppError('INSUFFICIENT_BALANCE', 402, { params: { required: formatSom(-amount), balance: formatSom(wallet.balance) } });
      }
      const revenue = await this.ledger.systemWalletId('platform_revenue');
      await this.ledger.post(tx, {
        type: amount > 0 ? 'bonus' : 'adjustment',
        key: `adjust:${randomUUID()}`,
        refType: 'user',
        refId: userId,
        description: reason,
        adminId,
        entries: [{ walletId: wallet.id, amount }, { walletId: revenue, amount: -amount }],
      });
      await tx.execute(sql`
        INSERT INTO admin_audit_log (admin_id, action, entity_type, entity_id, payload)
        VALUES (${adminId}, 'wallet.adjust', 'user', ${userId}, ${JSON.stringify({ amount, reason })}::jsonb)`);
      return this.ledger.userWallet(tx, userId);
    });
  }

  async financeSummary() {
    const res = await this.db.execute<{ revenue: string; clearing: string; user_balances: string; commissions_today: string; shifts_today: string; topups_today: string }>(sql`
      SELECT
        (SELECT balance FROM wallets WHERE type = 'platform_revenue') AS revenue,
        (SELECT balance FROM wallets WHERE type = 'gateway_clearing') AS clearing,
        (SELECT coalesce(sum(balance), 0) FROM wallets WHERE type = 'user') AS user_balances,
        (SELECT coalesce(sum(-e.amount), 0) FROM ledger_entries e JOIN ledger_transactions t ON t.id = e.transaction_id
          JOIN wallets w ON w.id = e.wallet_id
          WHERE t.type = 'commission' AND w.type = 'user' AND t.created_at >= date_trunc('day', now() AT TIME ZONE 'Asia/Bishkek') AT TIME ZONE 'Asia/Bishkek') AS commissions_today,
        (SELECT coalesce(sum(price), 0) FROM driver_shifts WHERE created_at >= date_trunc('day', now() AT TIME ZONE 'Asia/Bishkek') AT TIME ZONE 'Asia/Bishkek') AS shifts_today,
        (SELECT coalesce(sum(amount), 0) FROM payments WHERE status = 'succeeded' AND paid_at >= date_trunc('day', now() AT TIME ZONE 'Asia/Bishkek') AT TIME ZONE 'Asia/Bishkek') AS topups_today`);
    const r = res.rows[0];
    return {
      platformRevenue: Number(r.revenue),
      gatewayClearing: Number(r.clearing),
      userBalances: Number(r.user_balances),
      commissionsToday: Number(r.commissions_today),
      shiftsToday: Number(r.shifts_today),
      topupsToday: Number(r.topups_today),
    };
  }
}
