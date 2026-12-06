import { Inject, Injectable, Logger } from '@nestjs/common';
import { ENV } from '../../../config/config.module';
import { Env } from '../../../config/env';
import { formatSom } from '../../../shared/domain/money';
import { AppError } from '../../../shared/errors/app-error';
import { freedomPaySalt, freedomPaySignature, parseFreedomPayXml } from '../domain/freedompay';
import { CreatePaymentInput, CreatedPayment, PaymentProvider } from '../domain/payment-provider';

export const FREEDOMPAY_RESULT_PATH = 'payments/freedompay/result';

/**
 * Freedom Pay (PayBox) — карты Элкарт/Visa/Mastercard и электронные кошельки на странице оплаты агрегатора.
 * Протокол: init_payment.php → pg_redirect_url; итог — POST на result_url (подписанный), ответ — подписанный XML.
 * Перед запуском сверить с документацией из кабинета мерчанта (набор pg_* полей может отличаться по договору).
 */
@Injectable()
export class FreedomPayProvider extends PaymentProvider {
  readonly code = 'freedompay';
  private readonly logger = new Logger(FreedomPayProvider.name);

  constructor(@Inject(ENV) private readonly env: Env) {
    super();
  }

  isEnabled(): boolean {
    return !!(this.env.FREEDOMPAY_MERCHANT_ID && this.env.FREEDOMPAY_SECRET_KEY);
  }

  get secret(): string {
    return this.env.FREEDOMPAY_SECRET_KEY ?? '';
  }

  async create(input: CreatePaymentInput): Promise<CreatedPayment> {
    const script = 'init_payment.php';
    const params: Record<string, string> = {
      pg_merchant_id: this.env.FREEDOMPAY_MERCHANT_ID!,
      pg_order_id: input.paymentId,
      pg_amount: formatSom(input.amount),
      pg_currency: 'KGS',
      pg_description: input.description,
      pg_salt: freedomPaySalt(),
      pg_result_url: `${this.env.PUBLIC_API_URL.replace(/\/$/, '')}/api/v1/${FREEDOMPAY_RESULT_PATH}`,
      pg_request_method: 'POST',
      pg_user_phone: input.userPhone.replace(/^\+/, ''),
      pg_testing_mode: this.env.FREEDOMPAY_TESTING_MODE ? '1' : '0',
    };
    params.pg_sig = freedomPaySignature(script, params, this.secret);

    let xml: string;
    try {
      const res = await fetch(`${this.env.FREEDOMPAY_API_URL.replace(/\/$/, '')}/${script}`, {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams(params),
        signal: AbortSignal.timeout(15_000),
      });
      xml = await res.text();
    } catch (e) {
      this.logger.error(`init_payment failed: ${(e as Error).message}`);
      throw new AppError('PAYMENT_PROVIDER_UNAVAILABLE', 503);
    }
    const r = parseFreedomPayXml(xml);
    if (r.pg_status !== 'ok' || !r.pg_redirect_url) {
      this.logger.error(`init_payment rejected: ${r.pg_error_code ?? ''} ${r.pg_error_description ?? xml.slice(0, 200)}`);
      throw new AppError('PAYMENT_PROVIDER_UNAVAILABLE', 503);
    }
    return { status: 'pending', providerPaymentId: r.pg_payment_id ?? null, paymentUrl: r.pg_redirect_url };
  }
}
