import { Tariff } from '../domain/billing';
import { Payment } from '../application/payments.service';

export const presentTariff = (t: Tariff) => ({
  id: t.id,
  module: t.module,
  category_code: t.categoryCode,
  shift_price: t.shiftPrice,
  shift_hours: t.shiftHours,
  commission_percent: t.commissionPercent,
  commission_fixed: t.commissionFixed,
  min_balance_to_work: t.minBalanceToWork,
  is_active: t.isActive,
});

export const presentPayment = (p: Payment) => ({
  id: p.id,
  provider: p.provider,
  amount: p.amount,
  status: p.status,
  payment_url: p.paymentUrl,
  failure_reason: p.failureReason,
  created_at: p.createdAt.toISOString(),
  paid_at: p.paidAt?.toISOString() ?? null,
});
