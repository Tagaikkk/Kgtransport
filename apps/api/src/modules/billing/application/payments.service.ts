import { Inject, Injectable, Logger } from '@nestjs/common';
import { sql } from 'drizzle-orm';
import { DB, Db, DbTx } from '../../../infrastructure/db/db.module';
import { formatSom } from '../../../shared/domain/money';
import { AppError } from '../../../shared/errors/app-error';
import { TOPUP_MAX, TOPUP_MIN } from '../domain/billing';
import { freedomPayResponse, parseSomAmount, verifyFreedomPay } from '../domain/freedompay';
import { PAYMENT_PROVIDERS, PaymentProvider } from '../domain/payment-provider';
import { FreedomPayProvider } from '../infrastructure/freedompay.provider';
import { LedgerRepository } from '../infrastructure/ledger.repository';

export type PaymentStatus = 'created' | 'pending' | 'succeeded' | 'failed' | 'cancelled' | 'refunded';

export interface Payment {
  id: string;
  userId: string;
  provider: string;
  amount: number;
  status: PaymentStatus;
  paymentUrl: string | null;
  failureReason: string | null;
  createdAt: Date;
  paidAt: Date | null;
}

type PaymentRow = {
  id: string; user_id: string; provider: string; amount: string; status: PaymentStatus; payment_url: string | null;
  failure_reason: string | null; created_at: Date; paid_at: Date | null; wallet_id: string;
}

const toPayment = (r: PaymentRow): Payment => ({
  id: r.id, userId: r.user_id, provider: r.provider, amount: Number(r.amount), status: r.status, paymentUrl: r.payment_url,
  failureReason: r.failure_reason, createdAt: new Date(r.created_at), paidAt: r.paid_at ? new Date(r.paid_at) : null,
});

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Пополнение кошелька через агрегатор. Деньги зачисляются только по подписанному колбэку (или сразу — тестовый провайдер). */
@Injectable()
export class PaymentsService {
  private readonly logger = new Logger(PaymentsService.name);

  constructor(
    @Inject(DB) private readonly db: Db,
    private readonly ledger: LedgerRepository,
    @Inject(PAYMENT_PROVIDERS) private readonly providers: PaymentProvider[],
    private readonly freedomPay: FreedomPayProvider,
  ) {}

  enabledProviders(): string[] {
    return this.providers.filter((p) => p.isEnabled()).map((p) => p.code);
  }

  async createTopup(userId: string, amount: number, providerCode: string): Promise<Payment> {
    if (!Number.isInteger(amount) || amount < TOPUP_MIN || amount > TOPUP_MAX) {
      throw new AppError('AMOUNT_OUT_OF_RANGE', 422, { params: { min: formatSom(TOPUP_MIN), max: formatSom(TOPUP_MAX) } });
    }
    const provider = this.providers.find((p) => p.code === providerCode && p.isEnabled());
    if (!provider) throw new AppError('PAYMENT_PROVIDER_UNAVAILABLE', 422);

    const wallet = await this.ledger.userWallet(this.db, userId);
    const created = await this.db.execute<PaymentRow & { phone: string }>(sql`
      INSERT INTO payments (user_id, wallet_id, provider, amount) VALUES (${userId}, ${wallet.id}, ${provider.code}, ${amount})
      RETURNING *, (SELECT phone FROM users WHERE id = ${userId}) AS phone`);
    const payment = created.rows[0];

    let result;
    try {
      result = await provider.create({ paymentId: payment.id, amount, description: `Пополнение баланса KG Transport`, userPhone: payment.phone });
    } catch (e) {
      await this.db.execute(sql`UPDATE payments SET status = 'failed', failure_reason = 'init failed' WHERE id = ${payment.id}`);
      throw e;
    }
    await this.db.execute(sql`
      UPDATE payments SET status = 'pending', provider_payment_id = ${result.providerPaymentId}, payment_url = ${result.paymentUrl}
       WHERE id = ${payment.id}`);
    if (result.status === 'succeeded') await this.db.transaction((tx) => this.credit(tx, payment.id));
    return this.get(userId, payment.id);
  }

  async get(userId: string, id: string): Promise<Payment> {
    const res = await this.db.execute<PaymentRow>(sql`SELECT * FROM payments WHERE id = ${id} AND user_id = ${userId}`);
    if (!res.rows[0]) throw new AppError('NOT_FOUND', 404);
    return toPayment(res.rows[0]);
  }

  async list(status: PaymentStatus | null, limit: number): Promise<(Payment & { phone: string })[]> {
    const res = await this.db.execute<PaymentRow & { phone: string }>(sql`
      SELECT p.*, u.phone FROM payments p JOIN users u ON u.id = p.user_id
       ${status ? sql`WHERE p.status = ${status}` : sql``}
       ORDER BY p.created_at DESC LIMIT ${limit}`);
    return res.rows.map((r) => ({ ...toPayment(r), phone: r.phone }));
  }

  /** Зачисление: gateway_clearing → кошелёк пользователя. Идемпотентно по ключу topup:<payment>. */
  private async credit(tx: DbTx, paymentId: string): Promise<void> {
    const res = await tx.execute<PaymentRow>(sql`SELECT * FROM payments WHERE id = ${paymentId} FOR UPDATE`);
    const p = res.rows[0];
    if (!p || p.status === 'succeeded') return;
    const clearing = await this.ledger.systemWalletId('gateway_clearing');
    const amount = Number(p.amount);
    const txId = await this.ledger.post(tx, {
      type: 'topup',
      key: `topup:${p.id}`,
      refType: 'payment',
      refId: p.id,
      description: `Пополнение (${p.provider})`,
      entries: [{ walletId: clearing, amount: -amount }, { walletId: p.wallet_id, amount }],
    });
    await tx.execute(sql`
      UPDATE payments SET status = 'succeeded', paid_at = now(), failure_reason = NULL,
             ledger_tx_id = coalesce(${txId}, ledger_tx_id) WHERE id = ${p.id}`);
  }

  /** Колбэк Freedom Pay: всегда пишем сырое событие; деньги — только при верной подписи и совпадении суммы. */
  async handleFreedomPayResult(script: string, params: Record<string, string>): Promise<string> {
    const secret = this.freedomPay.secret;
    const reply = (status: 'ok' | 'rejected', description: string) => freedomPayResponse(script, status, description, secret);
    const signatureOk = this.freedomPay.isEnabled() && verifyFreedomPay(script, params, secret);
    const orderId = UUID.test(params.pg_order_id ?? '') ? params.pg_order_id : null;

    const found = orderId ? await this.db.execute<PaymentRow>(sql`SELECT * FROM payments WHERE id = ${orderId} AND provider = 'freedompay'`) : null;
    const payment = found?.rows[0];
    await this.db.execute(sql`
      INSERT INTO payment_events (payment_id, provider, payload, signature_ok)
      VALUES (${payment?.id ?? null}, 'freedompay', ${JSON.stringify(params)}::jsonb, ${signatureOk})`);

    if (!signatureOk) return reply('rejected', 'invalid signature');
    if (!payment) return reply('rejected', 'unknown order');

    if (params.pg_result !== '1') {
      await this.db.execute(sql`
        UPDATE payments SET status = 'failed', failure_reason = ${(params.pg_failure_description ?? 'declined').slice(0, 255)}
         WHERE id = ${payment.id} AND status IN ('created', 'pending')`);
      return reply('ok', 'failure recorded');
    }
    if (parseSomAmount(params.pg_amount) !== Number(payment.amount)) {
      this.logger.error(`amount mismatch for payment ${payment.id}: ${params.pg_amount}`);
      return reply('rejected', 'amount mismatch');
    }
    await this.db.transaction(async (tx) => {
      if (params.pg_payment_id) {
        await tx.execute(sql`UPDATE payments SET provider_payment_id = coalesce(provider_payment_id, ${params.pg_payment_id}) WHERE id = ${payment.id}`);
      }
      await this.credit(tx, payment.id);
    });
    return reply('ok', 'accepted');
  }
}
