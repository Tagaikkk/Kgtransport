import { Inject, Injectable } from '@nestjs/common';
import { ENV } from '../../../config/config.module';
import { Env } from '../../../config/env';
import { CreatedPayment, PaymentProvider } from '../domain/payment-provider';

/** Пополнение без денег — для разработки, QA и веб-демо. Запрещён в production (проверка в env). */
@Injectable()
export class TestPaymentProvider extends PaymentProvider {
  readonly code = 'test';

  constructor(@Inject(ENV) private readonly env: Env) {
    super();
  }

  isEnabled(): boolean {
    return this.env.PAYMENTS_TEST_PROVIDER && this.env.NODE_ENV !== 'production';
  }

  async create(): Promise<CreatedPayment> {
    return { status: 'succeeded', providerPaymentId: null, paymentUrl: null };
  }
}
