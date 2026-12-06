import { Module } from '@nestjs/common';
import { BillingService } from './application/billing.service';
import { PaymentsService } from './application/payments.service';
import { PAYMENT_PROVIDERS, PaymentProvider } from './domain/payment-provider';
import { FreedomPayProvider } from './infrastructure/freedompay.provider';
import { LedgerRepository } from './infrastructure/ledger.repository';
import { TestPaymentProvider } from './infrastructure/test-payment.provider';
import { AdminBillingController, BillingController, PaymentCallbacksController } from './presentation/billing.controller';

@Module({
  controllers: [BillingController, PaymentCallbacksController, AdminBillingController],
  providers: [
    LedgerRepository,
    BillingService,
    PaymentsService,
    FreedomPayProvider,
    TestPaymentProvider,
    {
      provide: PAYMENT_PROVIDERS,
      inject: [FreedomPayProvider, TestPaymentProvider],
      useFactory: (...providers: PaymentProvider[]) => providers,
    },
  ],
  exports: [BillingService],
})
export class BillingModule {}
