import { Logger } from '@nestjs/common';
import { AppError } from '../../shared/errors/app-error';
import { Locale } from '../../shared/i18n/locale';

export type OtpChannel = 'whatsapp' | 'sms';
export const OTP_CHANNELS: OtpChannel[] = ['whatsapp', 'sms'];

export interface OtpMessage { phone: string; code: string; locale: Locale }

/** Конкретный канал доставки (WhatsApp Cloud API, SMS-шлюз, ...). */
export interface OtpTransport {
  readonly channel: OtpChannel;
  send(msg: OtpMessage): Promise<void>;
}

/** Порт для auth: доставить код, вернуть фактически использованный канал. */
export abstract class OtpGateway {
  abstract deliver(msg: OtpMessage, preferred: OtpChannel): Promise<OtpChannel>;
}

/** Сначала предпочтительный канал, при сбое — остальные по порядку. */
export class FallbackOtpGateway extends OtpGateway {
  private readonly logger = new Logger('OtpGateway');

  constructor(private readonly transports: OtpTransport[]) {
    super();
  }

  async deliver(msg: OtpMessage, preferred: OtpChannel): Promise<OtpChannel> {
    const ordered = [...this.transports].sort((a, b) => Number(b.channel === preferred) - Number(a.channel === preferred));
    for (const t of ordered) {
      try {
        await t.send(msg);
        return t.channel;
      } catch (e) {
        this.logger.warn(`OTP via ${t.channel} failed: ${(e as Error).message}`);
      }
    }
    throw new AppError('OTP_DELIVERY_FAILED', 503);
  }
}

/** Только для разработки: код в лог сервера. */
export class ConsoleOtpTransport implements OtpTransport {
  private readonly logger = new Logger('DevOtp');
  constructor(readonly channel: OtpChannel) {}

  async send({ phone, code }: OtpMessage): Promise<void> {
    this.logger.warn(`[DEV OTP] ${phone} → ${code}`);
  }
}
