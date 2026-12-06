import { Global, Module } from '@nestjs/common';
import { ENV } from '../../config/config.module';
import { Env } from '../../config/env';
import { ConsoleOtpTransport, FallbackOtpGateway, OtpGateway, OtpTransport } from './otp-gateway';
import { WhatsAppOtpTransport } from './whatsapp.transport';

/**
 * live: WhatsApp → (SMS-шлюз). SMS-транспорт подключается как ещё один OtpTransport,
 * когда будет договор с локальным шлюзом (Nikita.kg и т.п.) — auth-модуль не меняется.
 */
@Global()
@Module({
  providers: [
    {
      provide: OtpGateway,
      inject: [ENV],
      useFactory: (env: Env): OtpGateway => {
        const transports: OtpTransport[] =
          env.OTP_PROVIDER === 'live'
            ? [new WhatsAppOtpTransport(env)]
            : [new ConsoleOtpTransport('whatsapp'), new ConsoleOtpTransport('sms')];
        return new FallbackOtpGateway(transports);
      },
    },
  ],
  exports: [OtpGateway],
})
export class OtpModule {}
