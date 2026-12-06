import type { ServiceModule } from '../../../infrastructure/db/schema';
import { percentOf, SOM } from '../../../shared/domain/money';

export const TOPUP_MIN = 50 * SOM;
export const TOPUP_MAX = 50_000 * SOM;

export interface Tariff {
  id: number;
  module: ServiceModule;
  categoryCode: string | null;
  shiftPrice: number | null;
  shiftHours: number;
  commissionPercent: number;
  commissionFixed: number;
  minBalanceToWork: number;
  isActive: boolean;
}

export type LedgerTxType = 'topup' | 'shift_purchase' | 'commission' | 'commission_refund' | 'bonus' | 'adjustment';

export interface WalletState { id: string; balance: number; creditLimit: number }

/** Комиссия платформы с суммы сделки (тыйыны). */
export function commissionFor(t: Pick<Tariff, 'commissionPercent' | 'commissionFixed'>, price: number): number {
  return percentOf(price, t.commissionPercent) + t.commissionFixed;
}

export const chargesCommission = (t: Pick<Tariff, 'commissionPercent' | 'commissionFixed'>) => t.commissionPercent > 0 || t.commissionFixed > 0;

/** Новая смена начинается сразу или с конца уже купленной — смены не пересекаются и не сгорают. */
export function nextShiftWindow(now: Date, coveredUntil: Date | null, hours: number): { startsAt: Date; endsAt: Date } {
  const startsAt = coveredUntil && coveredUntil > now ? coveredUntil : now;
  return { startsAt, endsAt: new Date(startsAt.getTime() + hours * 3600_000) };
}

export type WorkAccess =
  | { allowed: true; via: 'shift' | 'balance' }
  | { allowed: false; reason: 'SHIFT_REQUIRED' | 'BALANCE_TOO_LOW' };

/**
 * Может ли водитель брать заказы: активная смена — всегда; без смены — если модуль берёт комиссию
 * и на балансе не меньше порога (чтобы было из чего списать комиссию).
 */
export function workAccess(t: Tariff, hasActiveShift: boolean, balance: number): WorkAccess {
  if (hasActiveShift) return { allowed: true, via: 'shift' };
  if (!chargesCommission(t)) return { allowed: false, reason: 'SHIFT_REQUIRED' };
  if (balance < t.minBalanceToWork) return { allowed: false, reason: 'BALANCE_TOO_LOW' };
  return { allowed: true, via: 'balance' };
}

/** Можно ли списать сумму, не выходя за кредитный лимит. */
export const canDebit = (w: WalletState, amount: number) => w.balance - amount >= -w.creditLimit;
