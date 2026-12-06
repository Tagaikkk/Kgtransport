export interface CreatePaymentInput {
  paymentId: string;
  amount: number;
  description: string;
  userPhone: string;
}

export interface CreatedPayment {
  /** succeeded — провайдер подтвердил сразу (тестовый); pending — ждём колбэк */
  status: 'pending' | 'succeeded';
  providerPaymentId: string | null;
  paymentUrl: string | null;
}

/** Порт платёжного агрегатора. Новый агрегатор (O!Касса, MBank) = новая реализация + регистрация в BillingModule. */
export abstract class PaymentProvider {
  abstract readonly code: string;
  abstract isEnabled(): boolean;
  abstract create(input: CreatePaymentInput): Promise<CreatedPayment>;
}

export const PAYMENT_PROVIDERS = Symbol('PAYMENT_PROVIDERS');
